package AXI_Transaction_pkg ;

  import addr_type_e_pkg ::* ;
  import operation_e_pkg ::* ;

  class AXI_Transaction #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 16,
    parameter MEMORY_DEPTH = 1024
);
    /*====================================================================================================*/
    /*                                         Randomized Inputs                                          */
    /*====================================================================================================*/
    rand     logic     [ADDR_WIDTH-1:0]     AWADDR  ;
    rand     logic     [7:0]                AWLEN   ;   
    rand     logic     [2:0]                AWSIZE  ;


    rand     logic     [DATA_WIDTH-1:0]     WDATA [];




    rand     logic     [ADDR_WIDTH-1:0]     ARADDR  ;
    rand     logic     [7:0]                ARLEN   ;
    rand     logic     [2:0]                ARSIZE  ;

    


    rand addr_type_e addr_type ;
    rand operation_e operation ;

    //====================================================================================================
    //                                       Non Randomized Inputs                                        
    //====================================================================================================
    logic                          AWVALID ;
    logic                          WVALID  ;
    logic                          WLAST   ;
    logic                          BREADY  ;
    logic                          ARVALID ;
    logic                          RREADY  ;

    /*====================================================================================================*/
    /*                               Sampled Outputs (filled by Monitor)                                  */
    /*====================================================================================================*/
    logic                          AWREADY ;
    
    logic                          WREADY  ;
   
    logic     [1:0]                BRESP   ;
    logic                          BVALID  ;
   
    logic                          ARREADY ;
   
    logic     [DATA_WIDTH-1:0]     RDATA[] ;
    logic     [1:0]                RRESP[] ;
    logic                          RVALID  ;
    logic                          RLAST   ;
 

   //====================================================================================================//
    //                                             Constraints                                            //
    //====================================================================================================// 
    constraint awsize_c {
                       AWSIZE == 'b10 ;
                      }
					  
    constraint arsize_c {
                       ARSIZE == 'b10 ;
                      }	
    
    constraint awlen_c { AWLEN dist {0:/25 , [1:3]:/25 , [4:15]:/25 , [16:255]:/25};}
	
    constraint arlen_c { ARLEN dist {0:/25 , [1:3]:/25 , [4:15]:/25 , [16:255]:/25};}

    constraint wdata_c {
                        WDATA.size() ==  AWLEN + 1 ;
                       }	
						
    constraint operation_c {
                         operation dist { WRITE := 50 , READ := 50 } ;
                        }

    constraint addr_type_c {
                            addr_type dist {VALID_ADDR := 50 , OUT_OF_RANGE_ADDR := 25 , CROSS_4KB_ADDR := 25} ;
                           }
                 
    constraint write_addr_type_c {
                                  (operation == WRITE && addr_type == VALID_ADDR) -> (AWADDR + ((AWLEN + 1) << AWSIZE) <= 4096);
                                                 
                                  (operation == WRITE && addr_type == OUT_OF_RANGE_ADDR) -> (AWADDR + ((AWLEN + 1) << AWSIZE) > 4096);

                                  (operation == WRITE && addr_type == CROSS_4KB_ADDR) -> ((AWADDR & 12'hFFF) + ((AWLEN + 1) << AWSIZE) > 16'h1000);                                                                                                                                                  
                                 }
    constraint read_addr_type_c {
                                  (operation == READ && addr_type == VALID_ADDR) -> (ARADDR + ((ARLEN + 1) << ARSIZE) <= 4096);
                                                 
                                  (operation == READ && addr_type == OUT_OF_RANGE_ADDR) -> (ARADDR + ((ARLEN + 1) << ARSIZE) > 4096);

                                  (operation == READ && addr_type == CROSS_4KB_ADDR) -> ((ARADDR & 12'hFFF) + ((ARLEN + 1) << ARSIZE) > 16'h1000);                                                                                                                                                  
                                 }

    /*====================================================================================================*/
    /*                                          Display Function                                          */
    /*====================================================================================================*/
    function void display_transaction(string tag = "TRANSACTION");

        if (operation == WRITE)
        begin
            $display("============================================================");
            $display("%s", tag);
            $display("============================================================");
            $display("Operation   : %s", operation.name());
            $display("Address     : 0x%04h", AWADDR);
            $display("Address Type: %s", addr_type.name());
            $display("Burst LEN   : %0d", AWLEN);
            $display("Burst Beats : %0d", AWLEN + 1);
            $display("Burst SIZE  : %0d -> %0d bytes",AWSIZE,(1 << AWSIZE));
            foreach (WDATA[i])
                $display("WDATA[%0d]   : 0x%08h", i, WDATA[i]);
            $display("============================================================");
        end
        else if (operation == READ)
        begin
            $display("============================================================");
            $display("%s", tag);
            $display("============================================================");
            $display("Operation   : %s", operation.name());
            $display("Address     : 0x%04h", ARADDR);
            $display("Address Type: %s", addr_type.name());
            $display("Burst LEN   : %0d", ARLEN);
            $display("Burst Beats : %0d", ARLEN + 1);
            $display("Burst SIZE  : %0d -> %0d bytes",ARSIZE,(1 << ARSIZE));
            $display("============================================================");
        end
     endfunction

        
  endclass
endpackage
