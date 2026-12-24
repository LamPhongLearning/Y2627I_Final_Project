library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity ALU_32bit is
    Generic ( N : integer := 32 );
    Port ( 
        A          : in  STD_LOGIC_VECTOR (N-1 downto 0);
        B          : in  STD_LOGIC_VECTOR (N-1 downto 0);
        ALUControl : in  STD_LOGIC_VECTOR (1 downto 0);
        Result     : out STD_LOGIC_VECTOR (N-1 downto 0);
        ALUFlags   : out STD_LOGIC_VECTOR (3 downto 0) -- N, Z, C, V
    );
end ALU_32bit;

architecture Structural of ALU_32bit is

    -- 1. Khai báo các Component con
    component adder_subtractor is
        Generic ( N : integer := 32 );
        Port ( 
            A        : in  STD_LOGIC_VECTOR (N-1 downto 0);
            B        : in  STD_LOGIC_VECTOR (N-1 downto 0);
            Sub_ctrl : in  STD_LOGIC;
            Sum      : out STD_LOGIC_VECTOR (N-1 downto 0);
            Cout     : out STD_LOGIC
        );
    end component;

    component logic_unit is
        Generic ( N : integer := 32 );
        Port ( 
            A      : in  STD_LOGIC_VECTOR (N-1 downto 0);
            B      : in  STD_LOGIC_VECTOR (N-1 downto 0);
            AndOut : out STD_LOGIC_VECTOR (N-1 downto 0);
            OrOut  : out STD_LOGIC_VECTOR (N-1 downto 0)
        );
    end component;

    component mux4to1 is
        Generic ( N : integer := 32 );
        Port ( 
            D0  : in  STD_LOGIC_VECTOR (N-1 downto 0);
            D1  : in  STD_LOGIC_VECTOR (N-1 downto 0);
            D2  : in  STD_LOGIC_VECTOR (N-1 downto 0);
            D3  : in  STD_LOGIC_VECTOR (N-1 downto 0);
            Sel : in  STD_LOGIC_VECTOR (1 downto 0);
            Y   : out STD_LOGIC_VECTOR (N-1 downto 0)
        );
    end component;

    component flag_unit is
        Generic ( N : integer := 32 );
        Port ( 
            A_msb      : in  STD_LOGIC;
            B_msb      : in  STD_LOGIC;
            Sum_msb    : in  STD_LOGIC;
            Cout       : in  STD_LOGIC;
            ALUControl : in  STD_LOGIC_VECTOR (1 downto 0);
            Result     : in  STD_LOGIC_VECTOR (N-1 downto 0);
            ALUFlags   : out STD_LOGIC_VECTOR (3 downto 0)
        );
    end component;

    -- 2. Khai báo tín hiệu kết nối trung gian (Internal Wires)
    signal Sum_wire    : STD_LOGIC_VECTOR (N-1 downto 0);
    signal And_wire    : STD_LOGIC_VECTOR (N-1 downto 0);
    signal Or_wire     : STD_LOGIC_VECTOR (N-1 downto 0);
    signal Result_wire : STD_LOGIC_VECTOR (N-1 downto 0);
    signal Cout_wire   : STD_LOGIC;

begin

    -- 3. Kết nối cấu trúc (Structural Instantiation)
    U1_AdderSub: adder_subtractor
        generic map ( N => N )
        port map (
            A        => A,
            B        => B,
            Sub_ctrl => ALUControl(0),
            Sum      => Sum_wire,
            Cout     => Cout_wire
        );

    U2_Logic: logic_unit
        generic map ( N => N )
        port map (
            A      => A,
            B      => B,
            AndOut => And_wire,
            OrOut  => Or_wire
        );

    U3_Mux4to1: mux4to1
        generic map ( N => N )
        port map (
            D0  => Sum_wire, -- 00: Add
            D1  => Sum_wire, -- 01: Sub (dùng chung đường Sum_wire của bộ Adder/Subtractor)
            D2  => And_wire, -- 10: AND
            D3  => Or_wire,  -- 11: OR
            Sel => ALUControl,
            Y   => Result_wire
        );

    U4_Flags: flag_unit
        generic map ( N => N )
        port map (
            A_msb      => A(N-1),
            B_msb      => B(N-1),
            Sum_msb    => Sum_wire(N-1),
            Cout       => Cout_wire,
            ALUControl => ALUControl,
            Result     => Result_wire,
            ALUFlags   => ALUFlags
        );

    -- Đưa kết quả ra cổng Output
    Result <= Result_wire;

end Structural;