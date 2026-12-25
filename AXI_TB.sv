`timescale 1ns/1ps 


  import addr_type_e_pkg     ::* ;
  import operation_e_pkg     ::* ;
  import axi_response_e_pkg::*;
  import AXI_Transaction_pkg ::* ;
  import AXI_Generator_pkg   ::* ;
  import AXI_Driver_pkg      ::* ;
  import AXI_Monitor_pkg     ::* ;
  import AXI_Scoreboard_pkg  ::* ;
  import AXI_Env_pkg  ::* ;

module AXI_TB ;

  localparam DATA_WIDTH    = 32;
  localparam ADDR_WIDTH    = 16;
  localparam MEMORY_DEPTH  = 1024; 

  localparam clk_period = 10ns ;

  bit ACLK  ;

  initial
    begin
         ACLK = 0 ;
         forever
           begin
                #(clk_period/2) ACLK = ~ACLK ;
           end
    end

  AXI_Interface #(
        .DATA_WIDTH   (DATA_WIDTH),
        .ADDR_WIDTH   (ADDR_WIDTH),
        .MEMORY_DEPTH (MEMORY_DEPTH)
    )intrf(.ACLK(ACLK));

  axi4 #(
        .DATA_WIDTH   (DATA_WIDTH),
        .ADDR_WIDTH   (ADDR_WIDTH),
        .MEMORY_DEPTH (MEMORY_DEPTH)
    )DUT (
    .ACLK(intrf.ACLK),
    .ARESETn(intrf.ARESETn),
    .AWADDR(intrf.AWADDR),
    .AWLEN(intrf.AWLEN),
    .AWSIZE(intrf.AWSIZE),
    .AWVALID(intrf.AWVALID),
    .AWREADY(intrf.AWREADY),
    .WDATA(intrf.WDATA),
    .WVALID(intrf.WVALID),
    .WLAST(intrf.WLAST),
    .WREADY(intrf.WREADY),
    .BRESP(intrf.BRESP),
    .BVALID(intrf.BVALID),
    .BREADY(intrf.BREADY),
    .ARADDR(intrf.ARADDR),
    .ARLEN(intrf.ARLEN),
    .ARSIZE(intrf.ARSIZE),
    .ARVALID(intrf.ARVALID),
    .ARREADY(intrf.ARREADY),
    .RDATA(intrf.RDATA),
    .RRESP(intrf.RRESP),
    .RVALID(intrf.RVALID),
    .RLAST(intrf.RLAST),
    .RREADY(intrf.RREADY) 
);

AXI_Assertions #(
    .DATA_WIDTH   (DATA_WIDTH),
    .ADDR_WIDTH   (ADDR_WIDTH)
) sva_inst (
    .ACLK    (intrf.ACLK),
    .ARESETn (intrf.ARESETn),
    .AWADDR  (intrf.AWADDR),
    .AWLEN   (intrf.AWLEN),
    .AWSIZE  (intrf.AWSIZE),
    .AWVALID (intrf.AWVALID),
    .AWREADY (intrf.AWREADY),
    .WDATA   (intrf.WDATA),
    .WVALID  (intrf.WVALID),
    .WLAST   (intrf.WLAST),
    .WREADY  (intrf.WREADY),
    .BRESP   (intrf.BRESP),
    .BVALID  (intrf.BVALID),
    .BREADY  (intrf.BREADY),
    .ARADDR  (intrf.ARADDR),
    .ARLEN   (intrf.ARLEN),
    .ARSIZE  (intrf.ARSIZE),
    .ARVALID (intrf.ARVALID),
    .ARREADY (intrf.ARREADY),
    .RDATA   (intrf.RDATA),
    .RRESP   (intrf.RRESP),
    .RVALID  (intrf.RVALID),
    .RLAST   (intrf.RLAST),
    .RREADY  (intrf.RREADY)
);


  AXI_Env env ;

  initial
    begin
         env = new();
         env.vif = intrf ;
         env.run_env();
    end

  initial
    begin
         $dumpfile("AXI_TB.vcd");
         $dumpvars(0,AXI_TB);
    end


 
endmodule      