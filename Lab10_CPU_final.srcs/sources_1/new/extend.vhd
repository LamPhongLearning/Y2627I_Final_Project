library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity extend is
    port (instr_imm : in std_logic_vector(23 downto 0);
          imm_src : in std_logic_vector(1 downto 0);
          ext_imm : out std_logic_vector(31 downto 0));
end entity;

architecture rtl of extend is
begin
    -- Lab subset: imm8 has no rotate; imm12 is an unsigned byte offset.
    -- Branch displacement: sign_extend(imm24) * 4, NOT PC+4 based.
    with imm_src select
        ext_imm <= x"000000" & instr_imm(7 downto 0) when "00",
                   x"00000" & instr_imm(11 downto 0) when "01",
                   std_logic_vector(shift_left(resize(signed(instr_imm), 32), 2)) when "10",
                   (others => '0') when others;
end architecture;
