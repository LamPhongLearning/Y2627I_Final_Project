library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity top is
    port (
        clk       : in  STD_LOGIC;
        reset     : in  STD_LOGIC;
        ce        : in  STD_LOGIC := '1';
        DebugSel  : in  STD_LOGIC_VECTOR(3 downto 0) := (others => '0');
        pc        : out STD_LOGIC_VECTOR(31 downto 0);
        instr     : out STD_LOGIC_VECTOR(31 downto 0);
        DataAdr   : out STD_LOGIC_VECTOR(31 downto 0);
        WriteData : out STD_LOGIC_VECTOR(31 downto 0);
        ReadData  : out STD_LOGIC_VECTOR(31 downto 0);
        DebugData : out STD_LOGIC_VECTOR(31 downto 0);
        MemWrite  : out STD_LOGIC;
        Signature : out STD_LOGIC_VECTOR(7 downto 0)
    );
end top;

architecture Structural of top is
    type reg_mirror_t is array (0 to 14) of STD_LOGIC_VECTOR(31 downto 0);

    signal ce_latched   : STD_LOGIC := '1';
    signal cpu_clk      : STD_LOGIC;

    signal PC_s         : STD_LOGIC_VECTOR(31 downto 0);
    signal Instr_s      : STD_LOGIC_VECTOR(31 downto 0);
    signal ReadData_s   : STD_LOGIC_VECTOR(31 downto 0);
    signal DataAdr_s    : STD_LOGIC_VECTOR(31 downto 0);
    signal WriteData_s  : STD_LOGIC_VECTOR(31 downto 0);
    signal MemWrite_s   : STD_LOGIC;
    signal RegWrite_s   : STD_LOGIC;
    signal Result_s     : STD_LOGIC_VECTOR(31 downto 0);

    signal rf_mirror    : reg_mirror_t := (others => (others => '0'));
    signal sig_reg      : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
begin
    -- Glitch-free clock enable gate (passes clock during reset or when ce='1')
    process(clk, ce, reset)
    begin
        if clk = '0' then
            ce_latched <= ce or reset;
        end if;
    end process;
    cpu_clk <= clk and ce_latched;

    u_arm : entity work.arm
        port map (
            clk          => cpu_clk,
            reset        => reset,
            PC           => PC_s,
            Instr        => Instr_s,
            MemWrite     => MemWrite_s,
            ALUResult    => DataAdr_s,
            WriteData    => WriteData_s,
            ReadData     => ReadData_s,
            RegWrite_dbg => RegWrite_s,
            Result_dbg   => Result_s
        );

    u_imem : entity work.imem
        port map (
            a  => PC_s,
            rd => Instr_s
        );

    u_dmem : entity work.dmem
        port map (
            clk => cpu_clk,
            we  => MemWrite_s,
            a   => DataAdr_s,
            wd  => WriteData_s,
            rd  => ReadData_s
        );

    -- Non-intrusive architectural state mirror (R0..R14) & Signature capture (DMEM[100])
    process(cpu_clk)
        variable rd_idx : integer;
    begin
        if rising_edge(cpu_clk) then
            if reset = '1' then
                rf_mirror <= (others => (others => '0'));
                sig_reg   <= (others => '0');
            else
                if RegWrite_s = '1' and (not is_x(Instr_s(15 downto 12))) then
                    if Instr_s(15 downto 12) /= "1111" then
                        rd_idx := to_integer(unsigned(Instr_s(15 downto 12)));
                        rf_mirror(rd_idx) <= Result_s;
                    end if;
                end if;

                if MemWrite_s = '1' and (not is_x(DataAdr_s)) then
                    if to_integer(unsigned(DataAdr_s)) = 100 then
                        sig_reg <= WriteData_s(7 downto 0);
                    end if;
                end if;
            end if;
        end if;
    end process;

    -- Combinational DebugData mux: R0..R14 from mirror, R15 = PC + 8
    process(DebugSel, rf_mirror, PC_s)
    begin
        if is_x(DebugSel) then
            DebugData <= (others => '0');
        elsif DebugSel = "1111" then
            DebugData <= std_logic_vector(unsigned(PC_s) + 8);
        else
            DebugData <= rf_mirror(to_integer(unsigned(DebugSel)));
        end if;
    end process;

    pc        <= PC_s;
    instr     <= Instr_s;
    DataAdr   <= DataAdr_s;
    WriteData <= WriteData_s;
    ReadData  <= ReadData_s;
    MemWrite  <= MemWrite_s;
    Signature <= sig_reg;
end Structural;
