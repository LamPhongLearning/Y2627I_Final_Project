library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Testbench chuc nang, tu kiem tra TUNG lenh cua memfile.dat (65 lenh + dung tai KET_THUC).
-- Clock chay lien tuc, ce luon bang 1. Canh len tai 10, 20, 30 ... ns.
-- Lenh thu k (k = 1, 2, ...) nam trong [10k, 10k+10] ns, ghi ket qua tai canh len cuoi khoang.
entity top_tb is
end top_tb;

architecture Behavioral of top_tb is
    constant CLK_PERIOD : time := 10 ns;

    signal clk       : STD_LOGIC := '1';
    signal reset     : STD_LOGIC := '1';
    signal ce        : STD_LOGIC := '1';
    signal DebugSel  : STD_LOGIC_VECTOR(3 downto 0) := x"0";
    signal pc, instr, DataAdr, WriteData, ReadData, DebugData : STD_LOGIC_VECTOR(31 downto 0);
    signal MemWrite  : STD_LOGIC;
    signal Signature : STD_LOGIC_VECTOR(7 downto 0);

    -- Nhan ten lenh, chi de doc song (khong noi vao CPU)
    type lenh_t is (I_ADD, I_SUB, I_AND, I_ORR, I_LDR, I_STR, I_B, I_BNE, KHAC);
    signal lenh      : lenh_t;
    signal so_lenh   : natural := 0;
begin
    dut : entity work.top
        port map (clk => clk, reset => reset, ce => ce, DebugSel => DebugSel,
                  pc => pc, instr => instr, DataAdr => DataAdr,
                  WriteData => WriteData, ReadData => ReadData,
                  DebugData => DebugData, MemWrite => MemWrite,
                  Signature => Signature);

    clk <= not clk after CLK_PERIOD / 2;

    process(instr)
    begin
        lenh <= KHAC;
        case instr(27 downto 26) is
            when "00" =>
                case instr(24 downto 21) is
                    when "0100" => lenh <= I_ADD;
                    when "0010" => lenh <= I_SUB;
                    when "0000" => lenh <= I_AND;
                    when "1100" => lenh <= I_ORR;
                    when others => null;
                end case;
            when "01" => if instr(20) = '1' then lenh <= I_LDR; else lenh <= I_STR; end if;
            when "10" => if instr(31 downto 28) = "0001" then lenh <= I_BNE; else lenh <= I_B; end if;
            when others => null;
        end case;
    end process;

    stim_proc : process
        -- Kiem tra 1 lenh tai giua chu ky: PC, ALUResult, MemWrite va du lieu bo nho.
        procedure lenh_dp(e_pc, e_alu : natural) is
        begin
            wait until falling_edge(clk);
            so_lenh <= so_lenh + 1;
            assert to_integer(unsigned(pc)) = e_pc
                report "FAIL: PC=" & integer'image(to_integer(unsigned(pc))) & ", mong doi " & integer'image(e_pc) severity failure;
            assert to_integer(unsigned(DataAdr)) = e_alu
                report "FAIL: sai ALUResult tai PC=" & integer'image(e_pc) severity failure;
            assert MemWrite = '0'
                report "FAIL: MemWrite phai bang 0 tai PC=" & integer'image(e_pc) severity failure;
        end procedure;
        procedure lenh_str(e_pc, e_adr, e_wd : natural) is
        begin
            wait until falling_edge(clk);
            so_lenh <= so_lenh + 1;
            assert to_integer(unsigned(pc)) = e_pc and MemWrite = '1'
                   and to_integer(unsigned(DataAdr)) = e_adr and to_integer(unsigned(WriteData)) = e_wd
                report "FAIL: STR sai tai PC=" & integer'image(e_pc) severity failure;
            report "OK STR mem[" & integer'image(e_adr) & "] = " & integer'image(e_wd);
        end procedure;
        procedure lenh_ldr(e_pc, e_adr, e_rd : natural) is
        begin
            lenh_dp(e_pc, e_adr);
            assert to_integer(unsigned(ReadData)) = e_rd
                report "FAIL: LDR sai tai PC=" & integer'image(e_pc) severity failure;
            report "OK LDR mem[" & integer'image(e_adr) & "] = " & integer'image(e_rd);
        end procedure;

        type kq_t is array (0 to 7) of natural;
        constant KQ : kq_t := (0, 20, 9, 89, 25, 8, 14, 89);   -- R0..R7 khi ket thuc
    begin
        wait for 12 ns;                                -- reset dong bo tai canh 10 ns
        reset <= '0';

        lenh_dp(16#00#, 0);                            -- SUB R0, R15, R15
        lenh_dp(16#04#, 0);
        lenh_dp(16#08#, 1);
        lenh_dp(16#0C#, 5);
        for i in 0 to 4 loop                           -- GHI_MANG: ghi mang 1, 3, 5, 7, 9
            lenh_str(16#10#, 4 * i, 2 * i + 1);
            lenh_dp(16#14#, 2 * i + 3);
            lenh_dp(16#18#, 4 * i + 4);
            lenh_dp(16#1C#, 4 - i);
            lenh_dp(16#20#, 16#10#);                   -- BNE: ALU tinh dia chi dich
        end loop;
        lenh_dp(16#24#, 0);
        lenh_dp(16#28#, 5);
        lenh_dp(16#2C#, 0);
        for i in 0 to 4 loop                           -- TINH_TONG: tong = 1, 4, 9, 16, 25
            lenh_ldr(16#30#, 4 * i, 2 * i + 1);
            lenh_dp(16#34#, (i + 1) * (i + 1));
            lenh_dp(16#38#, 4 * i + 4);
            lenh_dp(16#3C#, 4 - i);
            lenh_dp(16#40#, 16#30#);
        end loop;
        lenh_dp(16#44#, 14);                           -- SUB thanh ghi
        lenh_dp(16#48#, 8);                            -- AND thanh ghi
        lenh_dp(16#4C#, 72);                           -- ORR tuc thi
        lenh_dp(16#50#, 89);                           -- ORR thanh ghi
        lenh_dp(16#54#, 9);                            -- AND tuc thi
        lenh_str(16#58#, 100, 89);
        lenh_ldr(16#5C#, 100, 89);
        lenh_dp(16#60#, 16#68#);                       -- B KET_THUC, bo qua lenh 0x64
        wait for 0 ns;                                 -- cho signal so_lenh cap nhat
        assert so_lenh = 65
            report "FAIL: sai so lenh" severity failure;
        for i in 1 to 3 loop
            lenh_dp(16#68#, 16#68#);                   -- KET_THUC: dung tai cho
        end loop;

        for r in 0 to 7 loop
            DebugSel <= std_logic_vector(to_unsigned(r, 4));
            wait for 1 ns;
            assert to_integer(unsigned(DebugData)) = KQ(r)
                report "FAIL: sai R" & integer'image(r) severity failure;
            report "OK R" & integer'image(r) & " = " & integer'image(KQ(r));
        end loop;
        assert Signature = x"59" report "FAIL: DMEM[100] phai bang 89" severity failure;
        report "PASS: 65 lenh dung, tong mang = 25, DMEM[100] = 89";
        wait;                                          -- clock va CPU van chay tiep
    end process;
end Behavioral;
