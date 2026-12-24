library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity adder_subtractor is
    Generic ( N : integer := 32 );
    Port ( 
        A        : in  STD_LOGIC_VECTOR (N-1 downto 0);
        B        : in  STD_LOGIC_VECTOR (N-1 downto 0);
        Sub_ctrl : in  STD_LOGIC; -- '0' for Add (00), '1' for Sub (01)
        Sum      : out STD_LOGIC_VECTOR (N-1 downto 0);
        Cout     : out STD_LOGIC
    );
end adder_subtractor;

architecture Behavioral of adder_subtractor is
    signal B_mux    : STD_LOGIC_VECTOR (N-1 downto 0);
    signal A_ext    : UNSIGNED (N downto 0);
    signal B_ext    : UNSIGNED (N downto 0);
    signal Cin_ext  : UNSIGNED (N downto 0);
    signal Sum_ext  : UNSIGNED (N downto 0);
begin
    -- 2:1 MUX để chọn B (khi Cộng) hoặc NOT B (khi Trừ)
    B_mux <= B when Sub_ctrl = '0' else not B;

    -- Mở rộng thêm 1 bit MSB ('0') để lấy cờ nhớ Cout ở bit thứ N
    A_ext   <= unsigned('0' & A);
    B_ext   <= unsigned('0' & B_mux);
    Cin_ext <= (0 => Sub_ctrl, others => '0');

    -- Thực hiện phép cộng bằng thư viện NUMERIC_STD
    Sum_ext <= A_ext + B_ext + Cin_ext;

    -- Tách kết quả N-bit và bit nhớ Cout
    Sum  <= std_logic_vector(Sum_ext(N-1 downto 0));
    Cout <= Sum_ext(N);
end Behavioral;