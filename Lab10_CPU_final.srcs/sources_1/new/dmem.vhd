library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity dmem is
    port (
        clk : in  STD_LOGIC;
        we  : in  STD_LOGIC;
        a   : in  STD_LOGIC_VECTOR(31 downto 0);
        wd  : in  STD_LOGIC_VECTOR(31 downto 0);
        rd  : out STD_LOGIC_VECTOR(31 downto 0)
    );
end dmem;

architecture Behavioral of dmem is
    type ram_type is array (0 to 63) of STD_LOGIC_VECTOR(31 downto 0);
    signal mem : ram_type := (others => (others => '0'));
begin
    -- Synchronous write on rising clock edge (Distributed LUTRAM friendly)
    process(clk)
    begin
        if rising_edge(clk) then
            if we = '1' and (not is_x(a(7 downto 2))) then
                mem(to_integer(unsigned(a(7 downto 2)))) <= wd;
            end if;
        end if;
    end process;

    -- Asynchronous (combinational) word-aligned read for single-cycle LDR
    process(a, mem)
    begin
        if is_x(a(7 downto 2)) then
            rd <= (others => '0');
        else
            rd <= mem(to_integer(unsigned(a(7 downto 2))));
        end if;
    end process;
end Behavioral;
