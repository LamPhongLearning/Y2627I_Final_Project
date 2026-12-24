library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity flag_unit is
    Generic ( N : integer := 32 );
    Port ( 
        A_msb      : in  STD_LOGIC;
        B_msb      : in  STD_LOGIC;
        Sum_msb    : in  STD_LOGIC;
        Cout       : in  STD_LOGIC;
        ALUControl : in  STD_LOGIC_VECTOR (1 downto 0);
        Result     : in  STD_LOGIC_VECTOR (N-1 downto 0);
        ALUFlags   : out STD_LOGIC_VECTOR (3 downto 0) -- (3)=N, (2)=Z, (1)=C, (0)=V
    );
end flag_unit;

architecture Behavioral of flag_unit is
    signal N_flag, Z_flag, C_flag, V_flag : STD_LOGIC;
    signal Zero_vec : STD_LOGIC_VECTOR (N-1 downto 0) := (others => '0');
begin
    -- 1. Negative Flag (N): MSB của Result bằng '1'
    N_flag <= Result(N-1);

    -- 2. Zero Flag (Z): Tất cả các bit của Result đều bằng '0'
    Z_flag <= '1' when (Result = Zero_vec) else '0';

    -- 3. Carry Flag (C): Có Cout trong phép tính số học (ALUControl(1) = '0')
    C_flag <= (not ALUControl(1)) and Cout;

    -- 4. Overflow Flag (V): Tràn số có dấu trong phép Cộng/Trừ
    V_flag <= (not ALUControl(1)) and (A_msb xor Sum_msb) and (not (ALUControl(0) xor A_msb xor B_msb));

    -- Ghép 4 cờ thành bus ALUFlags[3:0] theo thứ tự: N, Z, C, V
    ALUFlags <= N_flag & Z_flag & C_flag & V_flag;
end Behavioral;