interface AXI_Interface #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 16,
    parameter MEMORY_DEPTH = 1024
)(input bit ACLK);

    /*====================================================================================================*/
    /*                                        Signals Declaration                                         */
    /*====================================================================================================*/
     
    bit                            ARESETn;
    /*==================== Write address channel ====================*/
    logic     [ADDR_WIDTH-1:0]     AWADDR  ;
    logic     [7:0]                AWLEN   ;   
    logic     [2:0]                AWSIZE  ;
    logic                          AWVALID ;
    logic                          AWREADY ;

    /*==================== Write data channel ====================*/
    logic     [DATA_WIDTH-1:0]     WDATA   ;
    logic                          WVALID  ;
    logic                          WLAST   ;
    logic                          WREADY  ;

    /*==================== Write response channel ====================*/
    logic     [1:0]                BRESP   ;
    logic                          BVALID  ;
    logic                          BREADY  ;

    /*==================== Read address channel ====================*/
    logic     [ADDR_WIDTH-1:0]     ARADDR  ;
    logic     [7:0]                ARLEN   ;
    logic     [2:0]                ARSIZE  ;
    logic                          ARVALID ;
    logic                          ARREADY ;

    /*==================== Read data channel  ====================*/
    logic     [DATA_WIDTH-1:0]     RDATA   ;
    logic     [1:0]                RRESP   ;
    logic                          RVALID  ;
    logic                          RLAST   ;
    logic                          RREADY  ;

/*====================================================================================================*/
/*                                              Modports                                              */
/*====================================================================================================*/

/*==================== DUT modport  ====================*/
modport DUT (input  ACLK , ARESETn ,
             input  AWADDR , AWLEN , AWSIZE , AWVALID ,
             output AWREADY ,
             input  WDATA , WVALID , WLAST ,
             output WREADY ,
             input  BREADY ,
             output BRESP , BVALID ,
             input  ARADDR , ARLEN , ARSIZE , ARVALID ,
             output ARREADY ,
             input  RREADY ,
             output RDATA , RRESP , RVALID , RLAST 
             );

/*==================== TB modport  ====================*/
modport TB  (input  ACLK ,
             output ARESETn ,
             input  AWREADY ,
             output AWADDR , AWLEN , AWSIZE , AWVALID ,
             input  WREADY ,
             output WDATA , WVALID , WLAST ,
             input  BRESP , BVALID ,
             output BREADY ,
             input  ARREADY ,
             output ARADDR , ARLEN , ARSIZE , ARVALID ,
             input  RDATA , RRESP , RVALID , RLAST ,
             output RREADY 
             );

/*==================== Monitor modport  ====================*/
modport MON (input ACLK , ARESETn ,
             input AWADDR , AWLEN , AWSIZE , AWVALID , AWREADY ,
             input WDATA , WVALID , WLAST , WREADY ,
             input BREADY , BRESP , BVALID ,
             input ARADDR , ARLEN , ARSIZE , ARVALID , ARREADY ,
             input RREADY , RDATA , RRESP , RVALID , RLAST 
             );

endinterface
