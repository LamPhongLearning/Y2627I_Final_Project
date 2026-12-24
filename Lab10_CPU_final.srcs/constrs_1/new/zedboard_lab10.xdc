## ============================================================================
## ZedBoard Zynq-7000 (XC7Z020-CLG484-1) Constraints - Lab 10 Single-Cycle ARM
## VADJ Jumper J18 = 2.5V (Bank 34 Push Buttons & Bank 35 Slide Switches)
## ============================================================================

## 1. 100 MHz System Clock (Bank 13 - 3.3V)
set_property -dict {PACKAGE_PIN Y9 IOSTANDARD LVCMOS33} [get_ports CLK100MHZ]
create_clock -name sys_clk -period 10.000 -waveform {0.000 5.000} [get_ports CLK100MHZ]

## 2. Push Buttons (Bank 34 - 2.5V)
## BTNC: System reset (active-high)
## BTNL: Manual single-step, one press = one instruction
## BTNR: Data Probe hold button (display R0..R7 selected by SW2..SW0)
set_property -dict {PACKAGE_PIN P16 IOSTANDARD LVCMOS25} [get_ports BTNC]
set_property -dict {PACKAGE_PIN N15 IOSTANDARD LVCMOS25} [get_ports BTNL]
set_property -dict {PACKAGE_PIN R18 IOSTANDARD LVCMOS25} [get_ports BTNR]

## 3. User Slide Switches SW7..SW0 (Bank 35 - 2.5V)
## SW[2:0] = Register Probe select (R0..R7)
## SW[5]   = Auto speed ('0' = 2 instructions/s, '1' = 100 MHz), used when SW[6] = '1'
## SW[6]   = Clock mode ('0' = Manual BTNL step, '1' = Auto)
## SW[7]   = LED select ('0' = PC, '1' = program result at DMEM[100])
## SW[4:3] = unused
set_property -dict {PACKAGE_PIN F22 IOSTANDARD LVCMOS25} [get_ports {SW[0]}]
set_property -dict {PACKAGE_PIN G22 IOSTANDARD LVCMOS25} [get_ports {SW[1]}]
set_property -dict {PACKAGE_PIN H22 IOSTANDARD LVCMOS25} [get_ports {SW[2]}]
set_property -dict {PACKAGE_PIN F21 IOSTANDARD LVCMOS25} [get_ports {SW[3]}]
set_property -dict {PACKAGE_PIN H19 IOSTANDARD LVCMOS25} [get_ports {SW[4]}]
set_property -dict {PACKAGE_PIN H18 IOSTANDARD LVCMOS25} [get_ports {SW[5]}]
set_property -dict {PACKAGE_PIN H17 IOSTANDARD LVCMOS25} [get_ports {SW[6]}]
set_property -dict {PACKAGE_PIN M15 IOSTANDARD LVCMOS25} [get_ports {SW[7]}]

## 4. User LEDs LD7..LD0 (Bank 33 - 3.3V)
set_property -dict {PACKAGE_PIN T22 IOSTANDARD LVCMOS33} [get_ports {LD[0]}]
set_property -dict {PACKAGE_PIN T21 IOSTANDARD LVCMOS33} [get_ports {LD[1]}]
set_property -dict {PACKAGE_PIN U22 IOSTANDARD LVCMOS33} [get_ports {LD[2]}]
set_property -dict {PACKAGE_PIN U21 IOSTANDARD LVCMOS33} [get_ports {LD[3]}]
set_property -dict {PACKAGE_PIN V22 IOSTANDARD LVCMOS33} [get_ports {LD[4]}]
set_property -dict {PACKAGE_PIN W22 IOSTANDARD LVCMOS33} [get_ports {LD[5]}]
set_property -dict {PACKAGE_PIN U19 IOSTANDARD LVCMOS33} [get_ports {LD[6]}]
set_property -dict {PACKAGE_PIN U14 IOSTANDARD LVCMOS33} [get_ports {LD[7]}]
set_property DRIVE 8 [get_ports {LD[*]}]
set_property SLEW SLOW [get_ports {LD[*]}]

## 5. Asynchronous Human I/O Timing Exceptions
set_false_path -from [get_ports BTNC]
set_false_path -from [get_ports BTNL]
set_false_path -from [get_ports BTNR]
set_false_path -from [get_ports {SW[*]}]
set_false_path -to [get_ports {LD[*]}]

# Register probe (BTNR): cpu_clk is stopped before use_probe_reg rises, and restarts
# two CLK100MHZ cycles after it falls. Paths from the probe mux controls to the
# registers clocked by cpu_clk therefore have 2 cycles. Other endpoints keep 1 cycle.
set_multicycle_path 2 -setup -from [get_cells {use_probe_reg_reg* probe_reg_sel_reg[*]}] -to [get_cells -hierarchical -filter {IS_SEQUENTIAL && (NAME =~ u_arm/* || NAME =~ u_dmem/* || NAME =~ out_port_reg*)}]
set_multicycle_path 1 -hold  -from [get_cells {use_probe_reg_reg* probe_reg_sel_reg[*]}] -to [get_cells -hierarchical -filter {IS_SEQUENTIAL && (NAME =~ u_arm/* || NAME =~ u_dmem/* || NAME =~ out_port_reg*)}]
