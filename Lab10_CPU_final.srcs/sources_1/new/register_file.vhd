library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Fifteen stored registers. Address 15 is a read-only view of PC+8.
entity register_file is
    port (clk, reset, we3 : in std_logic;
          a1, a2, a3 : in std_logic_vector(3 downto 0);
          wd3, r15 : in std_logic_vector(31 downto 0);
          rd1, rd2 : out std_logic_vector(31 downto 0));
end entity;

architecture rtl of register_file is
    type reg_array is array(0 to 14) of std_logic_vector(31 downto 0);
    signal regs : reg_array := (others => (others => '0'));
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                regs <= (others => (others => '0'));
            elsif we3 = '1' and not is_x(a3) then
                if a3 /= "1111" then
                    regs(to_integer(unsigned(a3))) <= wd3;
                end if;
            end if;
        end if;
    end process;

    -- Guard unknown simulation addresses before numeric_std conversion.
    process(a1, a2, r15, regs)
    begin
        rd1 <= (others => '0');
        rd2 <= (others => '0');
        if not is_x(a1) then
            if a1 = "1111" then rd1 <= r15;
            else rd1 <= regs(to_integer(unsigned(a1))); end if;
        end if;
        if not is_x(a2) then
            if a2 = "1111" then rd2 <= r15;
            else rd2 <= regs(to_integer(unsigned(a2))); end if;
        end if;
    end process;
end architecture;
