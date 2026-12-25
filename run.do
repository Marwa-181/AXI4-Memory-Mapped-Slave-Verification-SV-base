transcript file transcript.txt
vdel -all
vlib work

# Compile design and verification files with full code coverage (+cover=sbecft)
vlog -sv +cover=sbecft axi_memory.v
vlog -sv +cover=sbecft axi4.v
vlog -sv addr_type_e_pkg.sv
vlog -sv operation_e_pkg.sv
vlog -sv axi_response_e_pkg.sv
vlog -sv AXI_Transaction_pkg.sv
vlog -sv AXI_Coverage_pkg.sv
vlog -sv AXI_Generator_pkg.sv
vlog -sv AXI_Driver_pkg.sv
vlog -sv AXI_Monitor_pkg.sv
vlog -sv AXI_Scoreboard_pkg.sv
vlog -sv AXI_Env_pkg.sv
vlog -sv AXI_Interface.sv
vlog -sv AXI_Assertions.sv
vlog -sv +cover=sbecft AXI_TB.sv

# Elaborate with coverage (-coverage) and assertion debug (-assertdebug) enabled
vsim -coverage -voptargs=+acc work.AXI_TB 

coverage exclude -scope /AXI_TB/DUT -togglenode AWSIZE[0] -comment "Fixed to 32-bit per specs"
coverage exclude -scope /AXI_TB/DUT -togglenode AWSIZE[2] -comment "Fixed to 32-bit per specs"
coverage exclude -scope /AXI_TB/DUT -togglenode ARSIZE[0] -comment "Fixed to 32-bit per specs"
coverage exclude -scope /AXI_TB/DUT -togglenode ARSIZE[2] -comment "Fixed to 32-bit per specs"
coverage exclude -scope /AXI_TB/DUT -togglenode write_size[0] -comment "Fixed to 32-bit per specs"
coverage exclude -scope /AXI_TB/DUT -togglenode write_size[2] -comment "Fixed to 32-bit per specs"
coverage exclude -scope /AXI_TB/DUT -togglenode read_size[0] -comment "Fixed to 32-bit per specs"
coverage exclude -scope /AXI_TB/DUT -togglenode read_size[2] -comment "Fixed to 32-bit per specs"
coverage exclude -scope /AXI_TB/DUT -togglenode BRESP[0] -comment "Unused bit: Only OKAY(00) and SLVERR(10) supported per spec"
coverage exclude -scope /AXI_TB/DUT -togglenode RRESP[0] -comment "Unused bit: Only OKAY(00) and SLVERR(10) supported per spec"
coverage exclude -scope /AXI_TB/DUT -togglenode read_state[2] -comment "4 states needs only 2 bits"
coverage exclude -scope /AXI_TB/DUT -togglenode write_state[2] -comment "4 states needs only 2 bits"
coverage exclude -scope /AXI_TB/DUT -togglenode mem_rdata_reg -comment "RTL Dead Logic - Unused signal"
coverage exclude -scope /AXI_TB/DUT -togglenode write_addr_incr[1] -comment "Fixed 4-byte increment per spec"
coverage exclude -scope /AXI_TB/DUT -togglenode read_addr_incr[1] -comment "Fixed 4-byte increment per spec"
coverage exclude -scope /AXI_TB/DUT -togglenode {write_addr_incr[15:3]} -comment "Fixed 4-byte increment per spec"
coverage exclude -scope /AXI_TB/DUT -togglenode {read_addr_incr[15:3]} -comment "Fixed 4-byte increment per spec"
coverage exclude -scope /AXI_TB/DUT/mem_inst -togglenode j -comment "Loop index variable in memory"

# 3. Exclude Unreachable Zero-Wait Handshake Conditions
coverage exclude -scope /AXI_TB/DUT -line 150 -code c -comment "Zero-wait state AW Handshake"
coverage exclude -scope /AXI_TB/DUT -line 169 -code c -comment "Zero-wait state W Handshake"
coverage exclude -scope /AXI_TB/DUT -line 180 -code c -comment "Unreachable write_burst_cnt==0 with WLAST==0"
coverage exclude -scope /AXI_TB/DUT -line 200 -code c -comment "Zero-wait state B Handshake"
coverage exclude -scope /AXI_TB/DUT -line 219 -code c -comment "Zero-wait state AR Handshake"
coverage exclude -scope /AXI_TB/DUT -line 257 -code c -comment "Zero-wait state R Handshake"


# Load wave configuration
do wave.do

# Run simulation
run -all

# Save Unified Coverage Database (.ucdb)
coverage save coverage.ucdb

# Generate detailed text reports for deliverables
coverage report -detail -cvg -output functional_coverage_report.txt
coverage report -detail -codeAll -output code_coverage_report.txt
assertion report -file assertion_report.txt -verbose -recursive /

