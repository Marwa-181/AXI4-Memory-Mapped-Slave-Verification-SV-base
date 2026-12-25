package AXI_Monitor_pkg ;

  import addr_type_e_pkg ::* ;
  import operation_e_pkg ::* ;
  import AXI_Transaction_pkg ::* ; 
  import AXI_Coverage_pkg    ::*;

  class AXI_Monitor ;

    virtual AXI_Interface vif;

    /*====================================================================================================*/
    /*                                             Mailboxes                                              */
    /*====================================================================================================*/
    mailbox #(AXI_Transaction) mon2scb_mbx ;
    mailbox #(int)             scb2mon_mbx ;

    /*====================================================================================================*/
    /*                                         Coverage Instance                                          */
    /*====================================================================================================*/
    AXI_Coverage cov;

    function new();
      cov = new();
    endfunction

    task run_monitor();
      forever
        begin
             @(posedge vif.ACLK) ;
 
             if(!vif.ARESETn)
               begin
                    capture_reset();
               end
             else
               begin
                    fork
                        capture_write();
                        capture_read();
                    join_any

                    disable fork ;
                end
        end
    endtask

    // 1. Add this classification function inside the AXI_Monitor class:
function automatic addr_type_e classify_address(bit [15:0] addr, bit [7:0] len, bit [2:0] size);
  int bytes_per_burst = (len + 1) * (1 << size);
  if ((addr & 12'hFFF) + bytes_per_burst > 16'h1000) begin
    return CROSS_4KB_ADDR;
  end else if ((addr >> 2) >= 1024) begin
    return OUT_OF_RANGE_ADDR;
  end else begin
    return VALID_ADDR;
  end
endfunction

    task automatic capture_reset();
      $display("[%0t][MON] Reset asserted   (ARESETn = 0)",$time);
      @(posedge vif.ARESETn) ;
      $display("[%0t][MON] Reset released   (ARESETn = 1)",$time);
    endtask

    task automatic capture_write();
      AXI_Transaction sampled ;
      int token ;

      sampled = new();
      
      // Wait for the write address handshake before sampling anything
do begin
      @(posedge vif.ACLK);
    end while (!vif.ARESETn || vif.AWVALID !== 1'b1 || vif.AWREADY !== 1'b1);

    sampled.operation = WRITE;
    sampled.AWADDR    = vif.AWADDR;
    sampled.AWLEN     = vif.AWLEN;
    sampled.AWSIZE    = vif.AWSIZE;

    if (!$isunknown(vif.AWLEN)) begin
        sampled.WDATA = new[sampled.AWLEN + 1];
    end else begin
        sampled.WDATA = new[1];
    end

    sampled.addr_type = classify_address(vif.AWADDR, vif.AWLEN, vif.AWSIZE);
    
       for(int i = 0 ; i <= sampled.AWLEN ; i++)
         begin
              while(!(vif.WVALID && vif.WREADY))
                begin
                     @(posedge vif.ACLK) ;
                end
              sampled.WDATA[i]  = vif.WDATA ;
              sampled.WLAST     = vif.WLAST ;

              @(negedge vif.ACLK);
         end

       while(!(vif.BVALID && vif.BREADY))
         begin
              @(posedge vif.ACLK) ;
         end
       sampled.BRESP = vif.BRESP ;

       // Sample functional coverage
       cov.sample(sampled);
   
       mon2scb_mbx.put(sampled) ;
       scb2mon_mbx.get(token);
    endtask
   
    task automatic capture_read();
      AXI_Transaction sampled ;
      int token ;

      sampled = new();
      
// Wait for the read address handshake before sampling anything
do begin
        @(posedge vif.ACLK);
    end while (!vif.ARESETn || vif.ARVALID !== 1'b1 || vif.ARREADY !== 1'b1);

    sampled.operation = READ;
    sampled.ARADDR    = vif.ARADDR;
    sampled.ARLEN     = vif.ARLEN;
    sampled.ARSIZE    = vif.ARSIZE;

    if (!$isunknown(vif.ARLEN)) begin
        sampled.RDATA = new[sampled.ARLEN + 1];
        sampled.RRESP = new[sampled.ARLEN + 1];
    end else begin
        sampled.RDATA = new[1];
        sampled.RRESP = new[1];
    end

    sampled.addr_type = classify_address(vif.ARADDR, vif.ARLEN, vif.ARSIZE);
       
       for(int i = 0 ; i <= sampled.ARLEN ; i++)
         begin
              while(!(vif.RVALID && vif.RREADY))
                begin
                     @(posedge vif.ACLK) ;
                end
              sampled.RDATA[i]  = vif.RDATA ;
              sampled.RLAST     = vif.RLAST ;
              sampled.RRESP[i]  = vif.RRESP ;

              @(negedge vif.ACLK);
         end
      
       // Sample functional coverage
       cov.sample(sampled);

       mon2scb_mbx.put(sampled) ;
       scb2mon_mbx.get(token);
    endtask
  endclass
endpackage
