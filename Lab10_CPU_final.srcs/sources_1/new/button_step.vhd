library ieee;
use ieee.std_logic_1164.all;

-- Active-high button: 2-FF synchronizer, stable-level debounce, one-cycle pulse.
entity button_step is
    generic (DEBOUNCE_CYCLES : positive := 1000000); -- 10 ms at 100 MHz
    port (clk, reset, button : in std_logic;
          pulse : out std_logic);
end entity;

architecture rtl of button_step is
    signal btn_meta, btn_sync : std_logic := '0';
    signal stable : std_logic := '0';
    signal count : natural range 0 to DEBOUNCE_CYCLES-1 := 0;
    attribute ASYNC_REG : string;
    attribute ASYNC_REG of btn_meta, btn_sync : signal is "TRUE";
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                btn_meta <= '0'; btn_sync <= '0';
                stable <= '0'; count <= 0; pulse <= '0';
            else
                btn_meta <= button; btn_sync <= btn_meta;
                pulse <= '0';
                if btn_sync = stable then
                    count <= 0;
                elsif count = DEBOUNCE_CYCLES-1 then
                    stable <= btn_sync;
                    count <= 0;
                    if btn_sync = '1' then pulse <= '1'; end if;
                else
                    count <= count + 1;
                end if;
            end if;
        end if;
    end process;
end architecture;
