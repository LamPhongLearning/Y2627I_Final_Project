library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use STD.TEXTIO.ALL;

entity imem is
    port (
        a  : in  STD_LOGIC_VECTOR(31 downto 0);
        rd : out STD_LOGIC_VECTOR(31 downto 0)
    );
end imem;

architecture Behavioral of imem is
    type ram_type is array (0 to 63) of STD_LOGIC_VECTOR(31 downto 0);

    function hex_char_to_slv(c : character) return STD_LOGIC_VECTOR is
        variable val : integer := 0;
    begin
        if (c >= '0' and c <= '9') then
            val := character'pos(c) - character'pos('0');
        elsif (c >= 'A' and c <= 'F') then
            val := character'pos(c) - character'pos('A') + 10;
        elsif (c >= 'a' and c <= 'f') then
            val := character'pos(c) - character'pos('a') + 10;
        else
            val := 0;
        end if;
        return std_logic_vector(to_unsigned(val, 4));
    end function;

    impure function init_rom return ram_type is
        file mem_file   : text;
        variable status : file_open_status;
        variable l      : line;
        variable ch     : character;
        variable good   : boolean;
        variable word   : STD_LOGIC_VECTOR(31 downto 0);
        variable temp   : ram_type := (others => (others => '0'));
        variable idx    : integer := 0;
        variable nib    : integer := 0;
    begin
        file_open(status, mem_file, "memfile.dat", read_mode);
        if status /= open_ok then
            file_open(status, mem_file, "../../../../Lab10_CPU_final.srcs/sources_1/new/memfile.dat", read_mode);
        end if;
        if status /= open_ok then
            file_open(status, mem_file, "../../Lab10_CPU_final.srcs/sources_1/new/memfile.dat", read_mode);
        end if;
        if status /= open_ok then
            file_open(status, mem_file, "Lab10_CPU_final.srcs/sources_1/new/memfile.dat", read_mode);
        end if;

        assert status = open_ok
            report "ERROR: Cannot open memfile.dat for Instruction Memory initialization!"
            severity failure;

        while (not endfile(mem_file)) and (idx < 64) loop
            readline(mem_file, l);
            word := (others => '0');
            nib  := 0;
            while nib < 8 loop
                read(l, ch, good);
                exit when not good;
                if (ch >= '0' and ch <= '9') or (ch >= 'A' and ch <= 'F') or (ch >= 'a' and ch <= 'f') then
                    word(31 - nib * 4 downto 28 - nib * 4) := hex_char_to_slv(ch);
                    nib := nib + 1;
                end if;
            end loop;
            if nib = 8 then
                temp(idx) := word;
                idx := idx + 1;
            end if;
        end loop;

        file_close(mem_file);
        return temp;
    end function;

    constant ROM : ram_type := init_rom;
begin
    process(a)
    begin
        if is_x(a(7 downto 2)) then
            rd <= (others => '0');
        else
            rd <= ROM(to_integer(unsigned(a(7 downto 2))));
        end if;
    end process;
end Behavioral;
