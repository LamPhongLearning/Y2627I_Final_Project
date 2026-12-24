library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity condlogic is
    port (
        clk      : in  STD_LOGIC;
        reset    : in  STD_LOGIC;
        Cond     : in  STD_LOGIC_VECTOR(3 downto 0);
        ALUFlags : in  STD_LOGIC_VECTOR(3 downto 0); -- (N, Z, C, V)
        FlagW    : in  STD_LOGIC_VECTOR(1 downto 0);
        PCS      : in  STD_LOGIC;
        RegW     : in  STD_LOGIC;
        MemW     : in  STD_LOGIC;
        PCSrc    : out STD_LOGIC;
        RegWrite : out STD_LOGIC;
        MemWrite : out STD_LOGIC
    );
end condlogic;

architecture Behavioral of condlogic is
    signal FlagWrite : STD_LOGIC_VECTOR(1 downto 0);
    signal Flags     : STD_LOGIC_VECTOR(3 downto 0) := "0000";
    signal CondEx    : STD_LOGIC;
    signal neg, zero, carry, overflow, ge : STD_LOGIC;
begin
    -- 1. Thanh ghi l?u c? tr?ng thái (N, Z) và (C, V)
    FlagWrite <= FlagW and (CondEx & CondEx);

    process(clk, reset)
    begin
        if reset = '1' then
            Flags <= "0000";
        elsif rising_edge(clk) then
            if FlagWrite(1) = '1' then
                Flags(3 downto 2) <= ALUFlags(3 downto 2); -- N, Z
            end if;
            if FlagWrite(0) = '1' then
                Flags(1 downto 0) <= ALUFlags(1 downto 0); -- C, V
            end if;
        end if;
    end process;

    -- 2. Kh?i ki?m tra ?i?u ki?n (Condition Check)
    neg      <= Flags(3);
    zero     <= Flags(2);
    carry    <= Flags(1);
    overflow <= Flags(0);
    ge       <= not (neg xor overflow);

    process(Cond, neg, zero, carry, overflow, ge)
    begin
        case Cond is
            when "0000" => CondEx <= zero;                    -- EQ
            when "0001" => CondEx <= not zero;                -- NE
            when "0010" => CondEx <= carry;                   -- CS/HS
            when "0011" => CondEx <= not carry;               -- CC/LO
            when "0100" => CondEx <= neg;                     -- MI
            when "0101" => CondEx <= not neg;                 -- PL
            when "0110" => CondEx <= overflow;                -- VS
            when "0111" => CondEx <= not overflow;            -- VC
            when "1000" => CondEx <= carry and (not zero);    -- HI
            when "1001" => CondEx <= (not carry) or zero;     -- LS
            when "1010" => CondEx <= ge;                      -- GE
            when "1011" => CondEx <= not ge;                  -- LT
            when "1100" => CondEx <= (not zero) and ge;       -- GT
            when "1101" => CondEx <= zero or (not ge);        -- LE
            when "1110" => CondEx <= '1';                     -- AL (Always)
            when others => CondEx <= '0';
        end case;
    end process;

    -- 3. Gating các tín hi?u ghi
    PCSrc    <= PCS  and CondEx;
    RegWrite <= RegW and CondEx;
    MemWrite <= MemW and CondEx;

end Behavioral;