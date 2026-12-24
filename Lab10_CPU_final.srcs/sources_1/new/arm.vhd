library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity arm is
    port (
        clk          : in  STD_LOGIC;
        reset        : in  STD_LOGIC;
        PC           : out STD_LOGIC_VECTOR(31 downto 0);
        Instr        : in  STD_LOGIC_VECTOR(31 downto 0);
        MemWrite     : out STD_LOGIC;
        ALUResult    : out STD_LOGIC_VECTOR(31 downto 0);
        WriteData    : out STD_LOGIC_VECTOR(31 downto 0);
        ReadData     : in  STD_LOGIC_VECTOR(31 downto 0);
        -- Non-intrusive observation taps for system debug/testbench
        RegWrite_dbg : out STD_LOGIC;
        Result_dbg   : out STD_LOGIC_VECTOR(31 downto 0)
    );
end arm;

architecture Structural of arm is
    signal ALUFlags      : STD_LOGIC_VECTOR(3 downto 0);
    signal RegSrc        : STD_LOGIC_VECTOR(1 downto 0);
    signal ImmSrc        : STD_LOGIC_VECTOR(1 downto 0);
    signal ALUControl    : STD_LOGIC_VECTOR(1 downto 0);
    signal RegWrite      : STD_LOGIC;
    signal ALUSrc        : STD_LOGIC;
    signal MemtoReg      : STD_LOGIC;
    signal PCSrc         : STD_LOGIC;
    signal MemWrite_ctrl : STD_LOGIC;
    signal Result_s      : STD_LOGIC_VECTOR(31 downto 0);
begin
    u_controller : entity work.controller
        port map (
            clk        => clk,
            reset      => reset,
            Instr      => Instr(31 downto 12),
            ALUFlags   => ALUFlags,
            RegSrc     => RegSrc,
            RegWrite   => RegWrite,
            ImmSrc     => ImmSrc,
            ALUSrc     => ALUSrc,
            ALUControl => ALUControl,
            MemWrite   => MemWrite_ctrl,
            MemtoReg   => MemtoReg,
            PCSrc      => PCSrc
        );

    u_datapath : entity work.arm_datapath
        port map (
            clk           => clk,
            reset         => reset,
            step_en       => '1',
            instr         => Instr,
            read_data     => ReadData,
            reg_src       => RegSrc,
            imm_src       => ImmSrc,
            alu_control   => ALUControl,
            reg_write     => RegWrite,
            alu_src       => ALUSrc,
            mem_to_reg    => MemtoReg,
            pc_src        => PCSrc,
            mem_write     => MemWrite_ctrl,
            pc            => PC,
            next_pc       => open,
            alu_result    => ALUResult,
            write_data    => WriteData,
            mem_write_out => MemWrite,
            alu_flags     => ALUFlags,
            src_a_debug   => open,
            src_b_debug   => open,
            ext_imm_debug => open,
            result_debug  => Result_s
        );

    RegWrite_dbg <= RegWrite;
    Result_dbg   <= Result_s;
end Structural;
