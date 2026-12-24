library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library UNISIM;
use UNISIM.VComponents.ALL;

entity zedboard_top is
    generic (
        DEBOUNCE_CYCLES : positive := 1000000;  -- 10 ms debounce at 100 MHz
        AUTO_DIV_CYCLES : positive := 50000000  -- 0.5 s per instruction (2 Hz) at 100 MHz
    );
    port (
        CLK100MHZ : in  STD_LOGIC;                    -- 100 MHz system clock (Y9)
        BTNC      : in  STD_LOGIC;                    -- System reset, active-high (P16)
        BTNL      : in  STD_LOGIC;                    -- Manual step button, 1 press = 1 instruction (N15)
        BTNR      : in  STD_LOGIC;                    -- Hold: show register R[SW2:0] (R18)
        SW        : in  STD_LOGIC_VECTOR(7 downto 0); -- SW7: show result, SW6: Auto/Manual, SW5: 100 MHz/2 Hz, SW2..0: R0..R7
        LD        : out STD_LOGIC_VECTOR(7 downto 0)  -- Default: PC(7:0); SW7=1: DMEM[100](7:0); Hold BTNR: R[SW2:0](7:0)
    );
end zedboard_top;

architecture Structural of zedboard_top is
    signal sw_meta, sw_sync       : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal probe_meta, probe_sync : STD_LOGIC := '0';
    signal rst_meta, rst_sync     : STD_LOGIC := '1';
    signal probe_guard            : STD_LOGIC := '0';

    attribute ASYNC_REG : string;
    attribute ASYNC_REG of sw_meta, sw_sync       : signal is "TRUE";
    attribute ASYNC_REG of probe_meta, probe_sync : signal is "TRUE";
    attribute ASYNC_REG of rst_meta, rst_sync     : signal is "TRUE";

    signal reset_hold    : STD_LOGIC := '1';
    signal cpu_reset_reg : STD_LOGIC := '1';
    signal use_probe_reg : STD_LOGIC := '0';
    signal probe_reg_sel : STD_LOGIC_VECTOR(2 downto 0) := (others => '0');

    -- Prevent synthesis from merging high-fanout cpu_reset_reg with low-fanout mux control FFs
    attribute KEEP : string;
    attribute KEEP of cpu_reset_reg, use_probe_reg : signal is "TRUE";

    signal auto_mode   : STD_LOGIC;
    signal fast_mode   : STD_LOGIC;
    signal out_port    : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal step_pulse  : STD_LOGIC;
    signal auto_pulse  : STD_LOGIC := '0';
    signal auto_cnt    : natural range 0 to AUTO_DIV_CYCLES - 1 := 0;

    signal cpu_clk_en  : STD_LOGIC := '0';
    signal cpu_clk     : STD_LOGIC;

    signal pc_s        : STD_LOGIC_VECTOR(31 downto 0);
    signal imem_instr  : STD_LOGIC_VECTOR(31 downto 0);
    signal probe_instr : STD_LOGIC_VECTOR(31 downto 0);
    signal arm_instr   : STD_LOGIC_VECTOR(31 downto 0);
    signal alu_res_s   : STD_LOGIC_VECTOR(31 downto 0);
    signal write_dat_s : STD_LOGIC_VECTOR(31 downto 0);
    signal read_dat_s  : STD_LOGIC_VECTOR(31 downto 0);
    signal mem_write_s : STD_LOGIC;
    signal probe_act   : STD_LOGIC;
begin
    -- 1. Synchronize asynchronous slide switches, reset (BTNC) and probe (BTNR) buttons,
    --    and register dedicated low-fanout probe mux controls for clean 100 MHz timing.
    process(CLK100MHZ)
    begin
        if rising_edge(CLK100MHZ) then
            sw_meta       <= SW;
            sw_sync       <= sw_meta;
            rst_meta      <= BTNC;
            rst_sync      <= rst_meta;
            reset_hold    <= rst_sync;
            cpu_reset_reg <= rst_meta or rst_sync or reset_hold;

            probe_meta    <= BTNR;
            probe_sync    <= probe_meta;
            probe_guard   <= probe_sync;

            if (rst_meta = '0' and rst_sync = '0' and reset_hold = '0' and probe_sync = '1') then
                use_probe_reg <= '1';
            else
                use_probe_reg <= '0';
            end if;
            probe_reg_sel <= sw_sync(2 downto 0);
        end if;
    end process;

    auto_mode <= sw_sync(6);
    fast_mode <= sw_sync(6) and sw_sync(5);
    probe_act <= probe_meta or probe_sync or probe_guard or use_probe_reg;

    -- 2. Debounce manual step button BTNL (reusing original Lab 8 button_step)
    u_btn_step : entity work.button_step
        generic map (
            DEBOUNCE_CYCLES => DEBOUNCE_CYCLES
        )
        port map (
            clk    => CLK100MHZ,
            reset  => cpu_reset_reg,
            button => BTNL,
            pulse  => step_pulse
        );

    -- 3. Slow 2 Hz clock-enable divider for automatic execution mode (SW6 = '1')
    process(CLK100MHZ)
    begin
        if rising_edge(CLK100MHZ) then
            if cpu_reset_reg = '1' or auto_mode = '0' or probe_act = '1' then
                auto_cnt   <= 0;
                auto_pulse <= '0';
            elsif auto_cnt = AUTO_DIV_CYCLES - 1 then
                auto_cnt   <= 0;
                auto_pulse <= '1';
            else
                auto_cnt   <= auto_cnt + 1;
                auto_pulse <= '0';
            end if;
        end if;
    end process;

    -- 4. CPU clock-enable control:
    --    - While BTNC='1': clock CPU to synchronously clear PC & RF immediately, stopping
    --      1 cycle before cpu_reset_reg releases so PC stays at 0x00.
    --    - SW6='1', SW5='1': clock enable stays at '1', CPU runs one instruction per 10 ns.
    --    - While BTNR='1': freeze CPU clock completely to preserve architectural state.
    process(CLK100MHZ)
    begin
        if rising_edge(CLK100MHZ) then
            if (rst_meta = '1' and rst_sync = '1') then
                cpu_clk_en <= '1';
            elsif cpu_reset_reg = '1' or probe_act = '1' then
                cpu_clk_en <= '0';
            elsif fast_mode = '1' then
                cpu_clk_en <= '1';
            elsif auto_mode = '1' then
                cpu_clk_en <= auto_pulse;
            else
                cpu_clk_en <= step_pulse;
            end if;
        end if;
    end process;

    -- Dedicated Zynq-7000 glitch-free global clock buffer with clock enable (BUFGCE)
    u_cpu_clk_buf : BUFGCE
        port map (
            O  => cpu_clk,
            CE => cpu_clk_en,
            I  => CLK100MHZ
        );

    -- 5. Non-intrusive Register Probe via instruction muxing (no modification to RF/Datapath)
    probe_instr <= x"E28" & ('0' & probe_reg_sel) & x"0000";
    arm_instr   <= probe_instr when use_probe_reg = '1' else imem_instr;

    -- 6. Complete Single-Cycle ARM System (ARM Core + IMEM + DMEM)
    u_arm : entity work.arm
        port map (
            clk       => cpu_clk,
            reset     => cpu_reset_reg,
            PC        => pc_s,
            Instr     => arm_instr,
            MemWrite  => mem_write_s,
            ALUResult    => alu_res_s,
            WriteData    => write_dat_s,
            ReadData     => read_dat_s,
            RegWrite_dbg => open,
            Result_dbg   => open
        );

    u_imem : entity work.imem
        port map (
            a  => pc_s,
            rd => imem_instr
        );

    u_dmem : entity work.dmem
        port map (
            clk => cpu_clk,
            we  => mem_write_s,
            a   => alu_res_s,
            wd  => write_dat_s,
            rd  => read_dat_s
        );

    -- 7. Output port: copy of the low byte the program stores at DMEM[100]
    process(cpu_clk)
    begin
        if rising_edge(cpu_clk) then
            if cpu_reset_reg = '1' then
                out_port <= (others => '0');
            elsif mem_write_s = '1' and alu_res_s(7 downto 2) = "011001" then  -- word 25, same decode as DMEM
                out_port <= write_dat_s(7 downto 0);
            end if;
        end if;
    end process;

    -- 8. LED multiplexer: hold BTNR -> R[SW2:0]; SW7='1' -> output port; otherwise PC
    LD <= alu_res_s(7 downto 0) when use_probe_reg = '1' else
          out_port              when sw_sync(7) = '1' else
          pc_s(7 downto 0);
end Structural;
