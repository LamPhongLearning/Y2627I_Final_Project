library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Testbench muc board: chi bam nut, gat switch va doc LED nhu thao tac that.
-- Dung cho Behavioral va Post-Implementation Timing Simulation cua zedboard_top.
-- CPU chay o 100 MHz (SW6 = SW5 = 1), dung chinh netlist se nap xuong board.
entity board_tb is
end board_tb;

architecture Behavioral of board_tb is
    component zedboard_top
        port (CLK100MHZ, BTNC, BTNL, BTNR : in STD_LOGIC;
              SW : in  STD_LOGIC_VECTOR(7 downto 0);
              LD : out STD_LOGIC_VECTOR(7 downto 0));
    end component;
    signal CLK100MHZ        : STD_LOGIC := '0';
    signal BTNC             : STD_LOGIC := '1';
    signal BTNL, BTNR       : STD_LOGIC := '0';
    signal SW               : STD_LOGIC_VECTOR(7 downto 0) := x"60";
    signal LD               : STD_LOGIC_VECTOR(7 downto 0);
    signal so_loi           : natural := 0;
begin
    dut : zedboard_top port map (CLK100MHZ => CLK100MHZ, BTNC => BTNC, BTNL => BTNL,
                                 BTNR => BTNR, SW => SW, LD => LD);
    CLK100MHZ <= not CLK100MHZ after 5 ns;

    process
        procedure kiem_tra(ten : string; mong_doi : natural) is
        begin
            if LD = std_logic_vector(to_unsigned(mong_doi, 8)) then
                report "OK " & ten & ": LD = " & integer'image(mong_doi);
            else
                so_loi <= so_loi + 1;
                report "FAIL " & ten & ": LD sai, mong doi " & integer'image(mong_doi) severity error;
            end if;
            wait for 0 ns;
        end procedure;
        type kq_t is array (0 to 7) of natural;
        constant KQ : kq_t := (0, 20, 9, 89, 25, 8, 14, 89);
    begin
        wait for 403 ns;                               -- qua xung GSR 100 ns cua netlist
        kiem_tra("PC khi giu reset", 0);
        BTNC <= '0';
        wait for 1000 ns;                              -- 65 lenh x 10 ns = 650 ns
        kiem_tra("PC dung tai KET_THUC", 16#68#);
        SW(7) <= '1'; wait for 100 ns;
        kiem_tra("Ket qua DMEM[100]", 89);
        SW(7) <= '0'; BTNR <= '1';
        for r in 0 to 7 loop
            SW(2 downto 0) <= std_logic_vector(to_unsigned(r, 3));
            wait for 100 ns;
            kiem_tra("R" & integer'image(r), KQ(r));
        end loop;
        BTNR <= '0'; wait for 100 ns;
        kiem_tra("PC sau khi nha BTNR", 16#68#);
        if so_loi = 0 then report "PASS: board_tb, 12 phep kiem tra deu dung";
        else report "FAIL: so loi = " & integer'image(so_loi) severity error; end if;
        wait;
    end process;
end Behavioral;
