package AXI_Scoreboard_pkg ;

  import addr_type_e_pkg     ::* ;
  import operation_e_pkg     ::* ;
  import axi_response_e_pkg::*;
  import AXI_Transaction_pkg ::* ;
  
  class AXI_Scoreboard ;
  
    /*====================================================================================================*/
    /*                                             Mailboxes                                              */
    /*====================================================================================================*/
    mailbox #(AXI_Transaction) mon2scb_mbx ;
    mailbox #(int)             scb2mon_mbx ; 

  
    /*====================================================================================================*/
    /*                                         Parameters                                                 */
    /*====================================================================================================*/

    localparam int DATA_WIDTH   = 32;
    localparam int ADDR_WIDTH   = 16;
    localparam int MEMORY_DEPTH = 1024;
    localparam int MEMORY_SIZE  = 4096;
	
    /*====================================================================================================*/
    /*                                      Golden Memory Model                                            */
    /*====================================================================================================*/

	logic [DATA_WIDTH-1 : 0] golden_mem [0 : MEMORY_DEPTH-1] ;
	
	/*====================================================================================================*/
    /*                                      Statistics                                                     */
    /*====================================================================================================*/
	
	int pass_count ;
	int fail_count ;
        int checked_count ;   // FIX #4: lets the env know exactly how many transactions have been scored
	
	/*====================================================================================================*/
    /*                                         Constructor                                                 */
    /*====================================================================================================*/

	function new();
	
	  this.pass_count = 0 ;
	  this.fail_count = 0 ;
          this.checked_count = 0 ;
	  
	  initialize_memory();
	  
	endfunction
	
    /*====================================================================================================*/
    /*                                   Initialize Golden Memory                                         */
    /*====================================================================================================*/
	
	function void initialize_memory();
	
	  foreach(golden_mem[i])
	    begin
	         golden_mem[i] = 0 ;
	    end
		
	endfunction
	
	/*====================================================================================================*/
    /*                                    Calculate Number of Beats                                       */
    /*====================================================================================================*/

	function int get_number_of_beats_write (AXI_Transaction txn);
	  
      return txn.AWLEN + 1 ;
	  
	endfunction
	
	function int get_number_of_beats_read (AXI_Transaction txn);
	
      return txn.ARLEN + 1 ;
	  
	endfunction
	
	/*====================================================================================================*/
    /*                                    Calculate Bytes Per Beat                                         */
    /*====================================================================================================*/
	
	function int get_bytes_per_beat_write (AXI_Transaction txn);
	
	  return 1 << txn.AWSIZE ;
	  
	endfunction
	
    function int get_bytes_per_beat_read (AXI_Transaction txn);
	
	  return 1 << txn.ARSIZE ;
	  
	endfunction
	
	/*====================================================================================================*/
    /*                                      READ Beat Address                                             */
    /*====================================================================================================*/
	
	function logic [ADDR_WIDTH-1:0] get_beat_address_read (AXI_Transaction txn , int beat);
	
	  int bytes_per_beat = get_bytes_per_beat_read(txn) ;
	  
	  return txn.ARADDR + (beat * bytes_per_beat) ;
	
	endfunction
	
	/*====================================================================================================*/
    /*                                      Address Classification                                        */
    /*====================================================================================================*/	
	
	function addr_type_e classify_address_write(AXI_Transaction txn);
	
	  int bytes_per_beat  = get_bytes_per_beat_write(txn);
	  int number_of_beats = get_number_of_beats_write(txn);
	  int bytes_per_burst = number_of_beats * bytes_per_beat ;
	
	  /*----------------------------------------------*/
      /* Unaligned address                            */
      /*----------------------------------------------*/  
	  
	  /*if(txn.AWADDR[1:0] != 2'b00)
	    begin
		     return UNALIGNED_ADDR ;
		end*/
		
      /*----------------------------------------------*/
      /* 4KB boundary crossing                        */
      /*----------------------------------------------*/
	
	  if((txn.AWADDR & 12'hFFF) + bytes_per_burst > 16'h1000)
	    begin
		     return CROSS_4KB_ADDR ;
        end 
	  
	  /*----------------------------------------------*/
      /* Out of memory range                          */
      /*----------------------------------------------*/
	
	  if((txn.AWADDR >> 2) >= MEMORY_DEPTH)
	    begin
		     return OUT_OF_RANGE_ADDR ;
        end
	  
	  /*----------------------------------------------*/
      /* Valid address                                */
      /*----------------------------------------------*/

      return VALID_ADDR ; 

	endfunction
	
	function addr_type_e classify_address_read (AXI_Transaction txn , int beat);
	
	  int beat_address = get_beat_address_read(txn , beat) ;
	  int bytes_per_beat = get_bytes_per_beat_read(txn);
	  int number_of_beats = get_number_of_beats_read(txn);
	  int bytes_per_burst = number_of_beats * bytes_per_beat ;
      
      /*----------------------------------------------*/
      /* Unaligned address                            */
      /*----------------------------------------------*/  
	  
	 /* if(beat_address[1:0] != 2'b00)
	    begin
		     return UNALIGNED_ADDR ;
		end*/
		
      /*----------------------------------------------*/
      /* 4KB boundary crossing                        */
      /*----------------------------------------------*/
	
	  if((txn.ARADDR & 12'hFFF) + bytes_per_burst > 16'h1000)
	    begin
		     return CROSS_4KB_ADDR ;
        end 
	  
	  /*----------------------------------------------*/
      /* Out of memory range                          */
      /*----------------------------------------------*/
	
	  if((beat_address >> 2) >= MEMORY_DEPTH)
	    begin
		     return OUT_OF_RANGE_ADDR ;
        end
	  
	  /*----------------------------------------------*/
      /* Valid address                                */
      /*----------------------------------------------*/

      return VALID_ADDR ; 	  
	
	endfunction
		
	/*====================================================================================================*/
    /*                                      Expected Response                                             */
    /*====================================================================================================*/
	
	function axi_response_e get_expected_bresp (AXI_Transaction txn);
	
	  addr_type_e addr_type = classify_address_write(txn) ;
	  
	  if(addr_type == VALID_ADDR)
	    begin 
		     return OKAY ;
		end
	  else 
	    begin 
		     return SLVERR ;
		end
		
	endfunction
	
	function axi_response_e get_expected_rresp (AXI_Transaction txn , int beat);
	
	  addr_type_e addr_type = classify_address_read(txn , beat) ;
	  
	  if(addr_type == VALID_ADDR)
	    begin 
		     return OKAY ;
		end
	  else 
	    begin 
		     return SLVERR ;
		end
		
	endfunction	
	
	/*====================================================================================================*/
    /*                                  Update Golden Memory for Write                                    */
    /*====================================================================================================*/

	function void update_golden_memory (AXI_Transaction txn);
	
	   int word_address ;
	   int number_of_beats ;
	
	   if(classify_address_write(txn) != VALID_ADDR)
	     begin
		      return ;
		 end
		 
	   number_of_beats = get_number_of_beats_write(txn) ;
	   
	   for(int i = 0 ; i < number_of_beats ; i++)
	     begin 
		      word_address = (txn.AWADDR >> 2) + i ;
			  
			  if(word_address < MEMORY_DEPTH)
			    begin
				     golden_mem[word_address] = txn.WDATA[i] ;
				end
		 end
		 
	endfunction
	
	/*====================================================================================================*/
    /*                                  Get Expected Read Data                                            */
    /*====================================================================================================*/
	
	function logic [DATA_WIDTH-1:0] get_expected_read_data(AXI_Transaction txn , int beat) ;
	
	  int beat_address = get_beat_address_read(txn , beat);
	  int word_address = beat_address >> 2 ;
	  
	  /*----------------------------------------------*/
      /* Invalid read beat                            */
      /*----------------------------------------------*/
	  
	  if(classify_address_read(txn , beat) != VALID_ADDR)
	    begin
		     return 0 ;
		end

      /*----------------------------------------------*/
      /* Return expected memory data                  */
      /*----------------------------------------------*/

      return golden_mem[word_address];		  
	
	endfunction
	
	/*====================================================================================================*/
    /*                                      Compare Write Transaction                                    */
    /*====================================================================================================*/
	
	task check_write (AXI_Transaction txn);
	
	  axi_response_e expected_bresp = get_expected_bresp(txn);
	  
$display("------------------------------------------------------------");
$display("SCOREBOARD WRITE CHECK [@%0t]",$time);
$display("Address       = 0x%04h", txn.AWADDR);
$display("Address Type  = %s", classify_address_write(txn).name());
$display("Expected RESP = %s", expected_bresp.name());
$display("Expected Value= %b", (expected_bresp == OKAY) ? 2'b00 : 2'b10);
$display("Actual RESP   = %b", txn.BRESP);
$display("------------------------------------------------------------");

if ((expected_bresp == OKAY && txn.BRESP == 2'b00) ||
    (expected_bresp == SLVERR && txn.BRESP == 2'b10))
begin
   $display("WRITE RESPONSE : PASS");
    pass_count++;
end
else
begin
    $error("WRITE RESPONSE : !!!!!!!!!FAIL!!!!!!!!!");
    $error("Expected = %s (%b)", expected_bresp.name(),
                                  (expected_bresp == OKAY) ? 2'b00 : 2'b10);
    $error("Actual   = %b", txn.BRESP);
    fail_count++;
end
       update_golden_memory(txn);
	
	endtask
	
    /*====================================================================================================*/
    /*                                      Compare Read Transaction                                     */
    /*====================================================================================================*/

    task check_read (AXI_Transaction txn);

      axi_response_e expected_rresp;

      int number_of_beats;

      bit transaction_pass;

      number_of_beats = get_number_of_beats_read(txn);


      // If any check fails, the whole transaction becomes FAIL.
      transaction_pass = 1'b1;


      $display("------------------------------------------------------------");
      $display("SCOREBOARD READ CHECK [@%0t]",$time);
      $display("Address       = 0x%04h", txn.ARADDR);
      $display("Number Beats  = %0d", number_of_beats);
      $display("------------------------------------------------------------");

      /*================================================================================================*/
      /*                              Check response for every beat                                    */
      /*================================================================================================*/

      for (int i = 0; i < number_of_beats; i++)
        begin

             expected_rresp = get_expected_rresp(txn, i);

             /*--------------------------------------------------------------------------------------------*/
             /* Check RRESP                                                                                */
             /*--------------------------------------------------------------------------------------------*/

if ((expected_rresp == OKAY && txn.RRESP[i] == 2'b00) ||
    (expected_rresp == SLVERR && txn.RRESP[i] == 2'b10))
begin
    $display("Beat %0d : RRESP PASS | Expected = %s (%b) | Actual = %b",
             i,
             expected_rresp.name(),
             (expected_rresp == OKAY) ? 2'b00 : 2'b10,
             txn.RRESP[i]);
end
else
begin
    $error("READ RESPONSE : FAIL");
    $error("Beat        = %0d", i);
    $error("Address     = 0x%04h", get_beat_address_read(txn, i));
    $error("Expected    = %s (%b)",
           expected_rresp.name(),
           (expected_rresp == OKAY) ? 2'b00 : 2'b10);
    $error("Actual      = %b", txn.RRESP[i]);

    transaction_pass = 1'b0;
end


             /*--------------------------------------------------------------------------------------------*/
             /* Check RDATA                                                                                 */
             /*--------------------------------------------------------------------------------------------*/

             if (expected_rresp == OKAY)
begin

    if (txn.RDATA[i] == get_expected_read_data(txn, i))
    begin
        $display("Beat %0d : RDATA PASS | Expected = 0x%08h | Actual = 0x%08h",
                 i,
                 get_expected_read_data(txn, i),
                 txn.RDATA[i]);
    end
    else
    begin
        $error("READ DATA : FAIL");
        $error("Beat       = %0d", i);
        $error("Address    = 0x%04h", get_beat_address_read(txn, i));
        $error("Expected   = 0x%08h", get_expected_read_data(txn, i));
        $error("Actual     = 0x%08h", txn.RDATA[i]);

        transaction_pass = 1'b0;
    end

end
             else
               begin

                    /*----------------------------------------------------------------------------------------*/
                    /* Invalid read: project expects zero data with SLVERR                                   */
                    /*----------------------------------------------------------------------------------------*/
if (txn.RDATA[i] == '0)
begin
    $display("Beat %0d : INVALID RDATA PASS | Expected = 0x00000000 | Actual = 0x%08h",
             i,
             txn.RDATA[i]);
end
else
begin
    $error("INVALID READ DATA : FAIL");
    $error("Beat       = %0d", i);
    $error("Address    = 0x%04h", get_beat_address_read(txn, i));
    $error("Expected   = 0x00000000");
    $error("Actual     = 0x%08h", txn.RDATA[i]);

    transaction_pass = 1'b0;
end

               end

        end


      /*--------------------------------------------------------------------------------------------*/
      /* Check RLAST                                                                                 */
      /*--------------------------------------------------------------------------------------------*/

      if (txn.RLAST)
        begin
            $display("RLAST : PASS");
        end
      else
        begin
           $error("RLAST : FAIL");
           transaction_pass = 1'b0;
        end
   
      /*--------------------------------------------------------------------------------------------*/
      /*  Final Transaction Result                                                                                 */
      /*--------------------------------------------------------------------------------------------*/
   
	  if (transaction_pass)
        begin

            $display("============================================================");
             $display("READ TRANSACTION : PASS");
            $display("============================================================");

             pass_count++;

        end
      else
        begin

             $display("============================================================");
             $display("READ TRANSACTION : FAIL");
             $display("============================================================");

             fail_count++;

        end

    endtask
	
	/*====================================================================================================*/
    /*                                      RUN SCOREBOARD                                                  */
    /*====================================================================================================*/
		
    task run_scoreboard();
      AXI_Transaction txn ;

      forever
        begin
             mon2scb_mbx.get(txn);
             
              $display("============================================================");
              $display("                SCOREBOARD TESTCASE #%0d", checked_count + 1);
              $display("============================================================");

             case(txn.operation)
               WRITE :begin
                           check_write(txn);
                      end
               READ  :begin
                           check_read(txn);
                      end
             endcase
           checked_count++ ;               // FIX #4
           scb2mon_mbx.put(1) ;
        end 
    endtask
	
	/*====================================================================================================*/
    /*                                      Final Report                                                   */
    /*====================================================================================================*/

    function void report();

      $display("============================================================");
      $display("                    SCOREBOARD REPORT");
      $display("============================================================");
      $display("PASS COUNT = %0d", pass_count);
      $display("FAIL COUNT = %0d", fail_count);
      $display("============================================================");

      if (fail_count == 0)
        $display("SCOREBOARD STATUS : PASS");
      else
        $display("SCOREBOARD STATUS : FAIL");

      $display("============================================================");

    endfunction
  endclass
endpackage

