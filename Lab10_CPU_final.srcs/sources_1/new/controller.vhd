library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity controller is
    port (
        clk        : in  STD_LOGIC;
        reset      : in  STD_LOGIC;
        Instr      : in  STD_LOGIC_VECTOR(31 downto 12);
        ALUFlags   : in  STD_LOGIC_VECTOR(3 downto 0);
        RegSrc     : out STD_LOGIC_VECTOR(1 downto 0);
        RegWrite   : out STD_LOGIC;
        ImmSrc     : out STD_LOGIC_VECTOR(1 downto 0);
        ALUSrc     : out STD_LOGIC;
        ALUControl : out STD_LOGIC_VECTOR(1 downto 0);
        MemWrite   : out STD_LOGIC;
        MemtoReg   : out STD_LOGIC;
        PCSrc      : out STD_LOGIC
    );
end controller;

architecture Structural of controller is
    component decoder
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
    end component;

    component condlogic
        port (
            clk      : in  STD_LOGIC;
            reset    : in  STD_LOGIC;
            Cond     : in  STD_LOGIC_VECTOR(3 downto 0);
            ALUFlags : in  STD_LOGIC_VECTOR(3 downto 0);
            FlagW    : in  STD_LOGIC_VECTOR(1 downto 0);
            PCS      : in  STD_LOGIC;
            RegW     : in  STD_LOGIC;
            MemW     : in  STD_LOGIC;
            PCSrc    : out STD_LOGIC;
            RegWrite : out STD_LOGIC;
            MemWrite : out STD_LOGIC
        );
    end component;

    signal FlagW : STD_LOGIC_VECTOR(1 downto 0);
    signal PCS, RegW, MemW : STD_LOGIC;
begin
    dec: decoder port map (
        Op         => Instr(27 downto 26),
        Funct      => Instr(25 downto 20),
        Rd         => Instr(15 downto 12),
        FlagW      => FlagW,
        PCS        => PCS,
        RegW       => RegW,
        MemW       => MemW,
        MemtoReg   => MemtoReg,
        ALUSrc     => ALUSrc,
        ImmSrc     => ImmSrc,
        RegSrc     => RegSrc,
        ALUControl => ALUControl
    );

    cl: condlogic port map (
        clk      => clk,
        reset    => reset,
        Cond     => Instr(31 downto 28),
        ALUFlags => ALUFlags,
        FlagW    => FlagW,
        PCS      => PCS,
        RegW     => RegW,
        MemW     => MemW,
        PCSrc    => PCSrc,
        RegWrite => RegWrite,
        MemWrite => MemWrite
    );
end Structural;