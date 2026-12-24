library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity logic_unit is
    Generic ( N : integer := 32 );
    Port ( 
        A      : in  STD_LOGIC_VECTOR (N-1 downto 0);
        B      : in  STD_LOGIC_VECTOR (N-1 downto 0);
        AndOut : out STD_LOGIC_VECTOR (N-1 downto 0);
        OrOut  : out STD_LOGIC_VECTOR (N-1 downto 0)
    );
end logic_unit;

architecture Behavioral of logic_unit is
begin
    AndOut <= A and B;
    OrOut  <= A or B;
end Behavioral;