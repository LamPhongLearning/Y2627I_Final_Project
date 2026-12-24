library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- IMEM and DMEM are EXTERNAL interfaces; no memory and no decoder here.
-- Manual controls must match Instr. step_en='1' gives one instruction/clock.
entity arm_datapath is
    port (
        clk, reset : in std_logic;
        step_en : in std_logic := '1';
        instr, read_data : in std_logic_vector(31 downto 0);
        reg_src, imm_src, alu_control : in std_logic_vector(1 downto 0);
        reg_write, alu_src, mem_to_reg, pc_src, mem_write : in std_logic;
        pc, next_pc, alu_result, write_data : out std_logic_vector(31 downto 0);
        mem_write_out : out std_logic;
        alu_flags : out std_logic_vector(3 downto 0);
        -- Observation ports: useful for assertions and the Vivado waveform.
        src_a_debug, src_b_debug, ext_imm_debug, result_debug : out std_logic_vector(31 downto 0)
    );
end entity;

architecture structural of arm_datapath is
    signal pc_i, pc_next_i, pc_plus4, pc_plus8 : std_logic_vector(31 downto 0);
    signal ra1, ra2 : std_logic_vector(3 downto 0);
    signal rd1, rd2, ext_imm_i, src_b, alu_i, result_i : std_logic_vector(31 downto 0);
    signal rf_we : std_logic;
begin
    u_pc : entity work.pc_register
        port map (clk => clk, reset => reset, en => step_en, d => pc_next_i, q => pc_i);
    pc_plus4 <= std_logic_vector(unsigned(pc_i) + 4);
    pc_plus8 <= std_logic_vector(unsigned(pc_i) + 8);
    pc_next_i <= result_i when pc_src = '1' else pc_plus4;

    ra1 <= "1111" when reg_src(0) = '1' else instr(19 downto 16);
    ra2 <= instr(15 downto 12) when reg_src(1) = '1' else instr(3 downto 0);
    rf_we <= reg_write and step_en and not reset;
    u_rf : entity work.register_file
        port map (clk => clk, reset => reset, we3 => rf_we,
                  a1 => ra1, a2 => ra2, a3 => instr(15 downto 12),
                  wd3 => result_i, r15 => pc_plus8, rd1 => rd1, rd2 => rd2);
    u_extend : entity work.extend
        port map (instr_imm => instr(23 downto 0), imm_src => imm_src, ext_imm => ext_imm_i);
    src_b <= ext_imm_i when alu_src = '1' else rd2;
    u_alu : entity work.ALU_32bit
        generic map (N => 32)
        port map (A => rd1, B => src_b, ALUControl => alu_control,
                  Result => alu_i, ALUFlags => alu_flags);
    result_i <= read_data when mem_to_reg = '1' else alu_i;
    pc <= pc_i;
    next_pc <= pc_next_i;
    alu_result <= alu_i;
    write_data <= rd2; -- Store data bypasses the ALUSrc mux.
    mem_write_out <= mem_write and step_en and not reset;
    src_a_debug <= rd1;
    src_b_debug <= src_b;
    ext_imm_debug <= ext_imm_i;
    result_debug <= result_i;
end architecture;
