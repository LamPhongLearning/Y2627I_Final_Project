library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity decoder is
    port (
        Op         : in  STD_LOGIC_VECTOR(1 downto 0);
        Funct      : in  STD_LOGIC_VECTOR(5 downto 0);
        Rd         : in  STD_LOGIC_VECTOR(3 downto 0);
        FlagW      : out STD_LOGIC_VECTOR(1 downto 0);
        PCS        : out STD_LOGIC;
        RegW       : out STD_LOGIC;
        MemW       : out STD_LOGIC;
        MemtoReg   : out STD_LOGIC;
        ALUSrc     : out STD_LOGIC;
        ImmSrc     : out STD_LOGIC_VECTOR(1 downto 0);
        RegSrc     : out STD_LOGIC_VECTOR(1 downto 0);
        ALUControl : out STD_LOGIC_VECTOR(1 downto 0)
    );
end decoder;

architecture Behavioral of decoder is
    signal controls   : STD_LOGIC_VECTOR(9 downto 0);
    signal Branch     : STD_LOGIC;
    signal ALUOp      : STD_LOGIC;
    signal RegW_i     : STD_LOGIC;
    signal alu_ctrl_i : STD_LOGIC_VECTOR(1 downto 0);
begin
    -- 1. Main Decoder
    -- controls = RegSrc(1:0) & ImmSrc(1:0) & ALUSrc & MemtoReg & RegW & MemW & Branch & ALUOp
    process(Op, Funct)
    begin
        case Op is
            when "00" =>
                if Funct(5) = '1' then
                    controls <= "0000101001"; -- Data-processing immediate
                else
                    controls <= "0000001001"; -- Data-processing register
                end if;
            when "01" =>
                if Funct(0) = '1' then
                    controls <= "0001111000"; -- LDR
                else
                    controls <= "1001100100"; -- STR (MemtoReg='0')
                end if;
            when "10" =>
                controls <= "0110100010";     -- Branch (B)
            when others =>
                controls <= "0000000000";
        end case;
    end process;

    RegSrc   <= controls(9 downto 8);
    ImmSrc   <= controls(7 downto 6);
    ALUSrc   <= controls(5);
    MemtoReg <= controls(4);
    RegW_i   <= controls(3);
    MemW     <= controls(2);
    Branch   <= controls(1);
    ALUOp    <= controls(0);

    RegW <= RegW_i;

    -- 2. ALU Decoder
    process(ALUOp, Funct, alu_ctrl_i)
    begin
        if ALUOp = '1' then
            case Funct(4 downto 1) is
                when "0100" => alu_ctrl_i <= "00"; -- ADD
                when "0010" => alu_ctrl_i <= "01"; -- SUB
                when "0000" => alu_ctrl_i <= "10"; -- AND
                when "1100" => alu_ctrl_i <= "11"; -- ORR
                when others => alu_ctrl_i <= "00";
            end case;
            FlagW(1) <= Funct(0);
            FlagW(0) <= Funct(0) and (not alu_ctrl_i(1));
        else
            alu_ctrl_i <= "00";
            FlagW      <= "00";
        end if;
    end process;

    ALUControl <= alu_ctrl_i;

    -- 3. PC Logic: Assert PCS when writing to R15 (PC) or executing Branch
    PCS <= '1' when ((Rd = "1111" and RegW_i = '1') or Branch = '1') else '0';
end Behavioral;
