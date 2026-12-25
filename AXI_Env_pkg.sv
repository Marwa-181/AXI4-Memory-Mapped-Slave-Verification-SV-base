package AXI_Env_pkg ;

  import addr_type_e_pkg     ::* ;
  import operation_e_pkg     ::* ;
  import axi_response_e_pkg::*;
  import AXI_Transaction_pkg ::* ;
  import AXI_Generator_pkg   ::* ;
  import AXI_Driver_pkg      ::* ;
  import AXI_Monitor_pkg     ::* ;
  import AXI_Scoreboard_pkg  ::* ;

  class AXI_Env ;

    AXI_Generator   gen ;
    AXI_Driver      drv ;
    AXI_Monitor     mon ;
    AXI_Scoreboard  scb ;

    virtual AXI_Interface vif ;
    

    mailbox #(AXI_Transaction) gen2drv_mbx ;
    mailbox #(int)             drv2gen_mbx ;

    mailbox #(AXI_Transaction) mon2scb_mbx ;
    mailbox #(int)             scb2mon_mbx ;

task run_env();
    
    gen2drv_mbx = new(1);
    drv2gen_mbx = new(1);
    mon2scb_mbx = new(1);
    scb2mon_mbx = new(1);

    gen = new();
    drv = new();
    mon = new();
    scb = new();

    gen.gen2drv_mbx = gen2drv_mbx;
    gen.drv2gen_mbx = drv2gen_mbx;

    drv.gen2drv_mbx = gen2drv_mbx;
    drv.drv2gen_mbx = drv2gen_mbx;
    
    mon.mon2scb_mbx = mon2scb_mbx;
    mon.scb2mon_mbx = scb2mon_mbx;

    scb.mon2scb_mbx = mon2scb_mbx;
    scb.scb2mon_mbx = scb2mon_mbx;

    drv.vif = vif;
    mon.vif = vif;

    // 1. Start components in background threads
    fork
      gen.run_generator();
      drv.run_driver();
      mon.run_monitor();
      scb.run_scoreboard();
    join_none

    // 2. Step A: Wait for Generator completion
    wait(gen.done == 1);

    // 3. Step B: Wait for Scoreboard with Timeout Guard (Prevents Infinite Hang)
    fork : wait_for_completion
      begin
        wait((scb.pass_count + scb.fail_count) == 2000);
      end
      begin
        // Give up to 1000 clock cycles for remaining transactions to flush
        repeat(1000) @(posedge vif.ACLK);
        $display("[ENV WARNING] Timeout reached before all 2000 transactions were scored.");
      end
    join_any
    disable wait_for_completion; // Stop whichever branch didn't finish first

    // 4. Step C: Final drain time
    repeat(20) @(posedge vif.ACLK);

    // 5. Report and finish safely
    scb.report();
    $finish;
endtask
  endclass
endpackage 
