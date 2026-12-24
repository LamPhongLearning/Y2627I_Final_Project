library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity mux4to1 is
    Generic ( N : integer := 32 );
    Port ( 
        D0  : in  STD_LOGIC_VECTOR (N-1 downto 0); -- 00: Add
        D1  : in  STD_LOGIC_VECTOR (N-1 downto 0); -- 01: Sub
        D2  : in  STD_LOGIC_VECTOR (N-1 downto 0); -- 10: AND
        D3  : in  STD_LOGIC_VECTOR (N-1 downto 0); -- 11: OR
        Sel : in  STD_LOGIC_VECTOR (1 downto 0);
        Y   : out STD_LOGIC_VECTOR (N-1 downto 0)
    );
end mux4to1;

architecture Behavioral of mux4to1 is
begin
    with Sel select
        Y <= D0 when "00",
             D1 when "01",
             D2 when "10",
             D3 when "11",
             (others => '0') when others;
end Behavioral;