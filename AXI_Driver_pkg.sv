package AXI_Driver_pkg;

  import addr_type_e_pkg ::* ;
  import operation_e_pkg ::* ;
  import AXI_Transaction_pkg ::* ;

  class AXI_Driver ;

    virtual AXI_Interface vif ; 

    /*====================================================================================================*/
    /*                                             Mailboxes                                              */
    /*====================================================================================================*/
    mailbox #(AXI_Transaction) gen2drv_mbx ;
    mailbox #(int)             drv2gen_mbx ;

task automatic apply_reset();

      vif.ARESETn = 1 ;
      @(posedge vif.ACLK) ;

      /*==================== Assert reset and force all master-driven signals to a safe idle value ====================*/
      vif.ARESETn = 0 ;
      vif.AWVALID = 0 ;
      vif.WVALID  = 0 ;
      vif.WLAST   = 0 ;
      vif.BREADY  = 0 ;
      vif.ARVALID = 0 ;
      vif.RREADY  = 0 ;

      vif.AWADDR  = '0 ;
      vif.AWLEN   = '0 ;
      vif.AWSIZE  = '0 ;
      vif.WDATA   = '0 ;
      vif.ARADDR  = '0 ;
      vif.ARLEN   = '0 ;
      vif.ARSIZE  = '0 ;

      /*==================== Wait 5 clock cycles ====================*/
      repeat(5) @(posedge vif.ACLK) ;

      /*==================== Release reset ====================*/
      vif.ARESETn = 1 ;
      @(negedge vif.ACLK) ;

      $display("[%0t][DRV] Reset applied and released, ARESETn = 1",$time);
    endtask

task automatic mid_sim_reset_thread();
  #350ns;
  $display("[%0t][DRV] Asserting Mid-Sim Reset 1...", $time);
 apply_reset();

  #600ns;
  $display("[%0t][DRV] Asserting Mid-Sim Reset 2...", $time);
  apply_reset();
endtask

task run_driver();
  AXI_Transaction txn;
  bit txn_in_progress = 0; 

  forever begin
    apply_reset();

    if (txn_in_progress) begin
      void'(drv2gen_mbx.try_put(1));
      txn_in_progress = 0;
    end
    fork : drive_block
      begin
        forever begin
          gen2drv_mbx.get(txn);
          txn_in_progress = 1;

          if (txn.operation == WRITE) begin
            drive_write(txn);
          end else if (txn.operation == READ) begin
            drive_read(txn);
          end

          drv2gen_mbx.put(1);
          txn_in_progress = 0; 
        end
      end

      begin
        
        @(negedge vif.ARESETn);
        $display("[%0t][DRV] Mid-sim Reset detected! Killing active transaction...", $time);
      end
    join_any

    
    disable drive_block;
  end
endtask

task automatic drive_write(ref AXI_Transaction txn);
  /*==================== Write Address Channel ====================*/
  @(negedge vif.ACLK);
  vif.AWADDR  = txn.AWADDR;
  vif.AWLEN   = txn.AWLEN;
  vif.AWSIZE  = txn.AWSIZE;
  vif.AWVALID = 1;

  /*==================== Wait for AW Handshake ====================*/
  do begin
       @(posedge vif.ACLK);
  end while(!(vif.AWREADY && vif.AWVALID));
  @(negedge vif.ACLK);
  vif.AWVALID = 0; 

  /*==================== Write Data Channel ====================*/
  for(int i = 0 ; i <= txn.AWLEN ; i++) begin                     
       vif.WDATA  = txn.WDATA[i];
       vif.WVALID = 1;
       vif.WLAST  = (i == txn.AWLEN);
                  
       do begin
            @(posedge vif.ACLK);
       end while(!(vif.WREADY && vif.WVALID));
       @(negedge vif.ACLK);
  end

  vif.WVALID = 0; 
  vif.WLAST  = 0;

  /*==================== Write Response Channel ====================*/
  vif.BREADY  = 1;
  do begin
       @(posedge vif.ACLK);
  end while(!(vif.BVALID && vif.BREADY));
  
  @(negedge vif.ACLK);
  vif.BREADY = 0; 
endtask

task automatic drive_read(ref AXI_Transaction txn);
  /*==================== Read Address Channel ====================*/
  @(negedge vif.ACLK);
  vif.ARADDR  = txn.ARADDR;
  vif.ARLEN   = txn.ARLEN;
  vif.ARSIZE  = txn.ARSIZE;
  vif.ARVALID = 1;

  /*==================== Wait for AR Handshake ====================*/
  do begin
       @(posedge vif.ACLK);
  end while(!(vif.ARREADY && vif.ARVALID));

  @(negedge vif.ACLK);
  vif.ARVALID = 0; 

  /*==================== Read Data Channel ====================*/ 
  vif.RREADY = 1;
  forever begin
      @(posedge vif.ACLK);
      if (vif.RVALID && vif.RREADY) begin
           if (vif.RLAST) break;
      end
  end
  
  @(negedge vif.ACLK);
  vif.RREADY = 0; 
endtask

        
  endclass
endpackage
