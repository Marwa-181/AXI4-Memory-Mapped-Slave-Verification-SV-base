package AXI_Generator_pkg ;

  import addr_type_e_pkg ::* ;
  import operation_e_pkg ::* ;
  import AXI_Transaction_pkg ::* ;
  
  class AXI_Generator ;

    /*====================================================================================================*/
    /*                                             Mailboxes                                              */
    /*====================================================================================================*/
    mailbox #(AXI_Transaction) gen2drv_mbx ;
    mailbox #(int)             drv2gen_mbx ;

    int unsigned num_transactions = 2000 ;
    bit done = 0 ;
    int unsigned total_sent = 0 ;   // FIX #4: total txns pushed, incl. auto read-backs, so the env
                                     // knows exactly how many the scoreboard must finish checking.

    task automatic send(AXI_Transaction txn);
      // Small helper so both the randomized stimulus and the deterministic
      // read-back below go through the exact same put/get handshake.
      int token ;
      gen2drv_mbx.put(txn);
      drv2gen_mbx.get(token);
      total_sent++ ;
    endtask
       
    task automatic send_readback(AXI_Transaction wr_txn);
      /*====================================================================================================*/
      /* FIX #6 (write/memory-equality check): build a deterministic READ that targets the exact same       */
      /* address/burst that the preceding WRITE used. It is NOT randomized - ARADDR/ARLEN/ARSIZE are copied */
      /* directly from the write, and addr_type is forced to VALID_ADDR so the read is guaranteed legal.    */
      /* This gives us an explicit, protocol-level "write it, then read it straight back" check: the        */
      /* scoreboard's check_read() compares the DUT's actual RDATA against golden_mem, which was populated  */
      /* by this exact write in update_golden_memory(). So RDATA == golden_mem == WDATA that was sent =>    */
      /* the data really landed in the DUT's memory at that address, not just in our model.                 */
      /*====================================================================================================*/
      AXI_Transaction rd_txn ;
      rd_txn = new();
      rd_txn.operation = READ ;
      rd_txn.addr_type = VALID_ADDR ;
      rd_txn.ARADDR    = wr_txn.AWADDR ;
      rd_txn.ARLEN     = wr_txn.AWLEN  ;
      rd_txn.ARSIZE    = wr_txn.AWSIZE ;

      rd_txn.display_transaction("GEN - READBACK (verifies write)");

      send(rd_txn);
    endtask

    task run_generator();
      AXI_Transaction txn ;

      repeat(num_transactions)
        begin
             txn = new();

             assert(txn.randomize()) else $fatal(1,"Randomization Failed");

             txn.display_transaction("GEN");

             send(txn);;   

              // Only a VALID_ADDR write is guaranteed to actually land in memory
             // (illegal writes are dropped by update_golden_memory), so only
             // those get an automatic read-back verification.
          //if (txn.operation == WRITE && txn.addr_type == VALID_ADDR)
          //send_readback(txn);           
        end
      done = 1 ;
      $display("[%0t][GEN] , Generator Finished , %0d Transaction send",$time,num_transactions);
    endtask
  endclass
endpackage

