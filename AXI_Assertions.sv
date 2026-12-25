module AXI_Assertions #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 16
)(
    input logic                 ACLK,
    input logic                 ARESETn,

    // Write Address Channel
    input logic [ADDR_WIDTH-1:0] AWADDR,
    input logic [7:0]            AWLEN,
    input logic [2:0]            AWSIZE,
    input logic                  AWVALID,
    input logic                  AWREADY,

    // Write Data Channel
    input logic [DATA_WIDTH-1:0] WDATA,
    input logic                  WVALID,
    input logic                  WLAST,
    input logic                  WREADY,

    // Write Response Channel
    input logic [1:0]            BRESP,
    input logic                  BVALID,
    input logic                  BREADY,

    // Read Address Channel
    input logic [ADDR_WIDTH-1:0] ARADDR,
    input logic [7:0]            ARLEN,
    input logic [2:0]            ARSIZE,
    input logic                  ARVALID,
    input logic                  ARREADY,

    // Read Data Channel
    input logic [DATA_WIDTH-1:0] RDATA,
    input logic [1:0]            RRESP,
    input logic                  RVALID,
    input logic                  RLAST,
    input logic                  RREADY
);

  default clocking cb @(posedge ACLK); endclocking;
  default disable iff (!ARESETn);

  //------------------------------------------------------------------------
  // 1. Reset Assertion: VALID signals must be LOW during active reset
  //------------------------------------------------------------------------
  property p_reset_valid_low;
    @cb !ARESETn |-> (!AWVALID && !WVALID && !BVALID && !ARVALID && !RVALID);
  endproperty
  assert_reset_valid_low: assert property (disable iff (1'b0) p_reset_valid_low)
    else $error("[SVA ERROR] Handshake VALID signals must be 0 while ARESETn is active LOW");

  //------------------------------------------------------------------------
  // 2. AW Channel Stability (Supports Zero-Wait and Multi-Wait states)
  //------------------------------------------------------------------------
  property p_awvalid_stable;
    @cb AWVALID |-> AWREADY or (1'b1 ##1 (AWVALID && $stable(AWADDR) && $stable(AWLEN) && $stable(AWSIZE)));
  endproperty
  assert_awvalid_stable: assert property (p_awvalid_stable)
    else $error("[SVA ERROR] AWADDR/AWLEN/AWSIZE modified before AWREADY handshake");

  //------------------------------------------------------------------------
  // 3. W Channel Stability
  //------------------------------------------------------------------------
  property p_wvalid_stable;
    @cb WVALID |-> WREADY or (1'b1 ##1 (WVALID && $stable(WDATA) && $stable(WLAST)));
  endproperty
  assert_wvalid_stable: assert property (p_wvalid_stable)
    else $error("[SVA ERROR] WDATA/WLAST modified before WREADY handshake");

  //------------------------------------------------------------------------
  // 4. AR Channel Stability
  //------------------------------------------------------------------------
  property p_arvalid_stable;
    @cb ARVALID |-> ARREADY or (1'b1 ##1 (ARVALID && $stable(ARADDR) && $stable(ARLEN) && $stable(ARSIZE)));
  endproperty
  assert_arvalid_stable: assert property (p_arvalid_stable)
    else $error("[SVA ERROR] ARADDR/ARLEN/ARSIZE modified before ARREADY handshake");

  //------------------------------------------------------------------------
  // 5. B Channel Stability
  //------------------------------------------------------------------------
  property p_bvalid_stable;
    @cb BVALID |-> BREADY or (1'b1 ##1 (BVALID && $stable(BRESP)));
  endproperty
  assert_bvalid_stable: assert property (p_bvalid_stable)
    else $error("[SVA ERROR] BRESP modified before BREADY handshake");

  //------------------------------------------------------------------------
  // 6. R Channel Stability
  //------------------------------------------------------------------------
  property p_rvalid_stable;
    @cb RVALID |-> RREADY or (1'b1 ##1 (RVALID && $stable(RDATA) && $stable(RRESP) && $stable(RLAST)));
  endproperty
  assert_rvalid_stable: assert property (p_rvalid_stable)
    else $error("[SVA ERROR] RDATA/RRESP/RLAST modified before RREADY handshake");

  //------------------------------------------------------------------------
  // 7. Response Encoding Validity
  //------------------------------------------------------------------------
  property p_bresp_valid_code;
    @cb BVALID |-> (BRESP == 2'b00 || BRESP == 2'b10);
  endproperty
  assert_bresp_valid_code: assert property (p_bresp_valid_code)
    else $error("[SVA ERROR] BRESP returned invalid encoding (must be 2'b00 or 2'b10)");

  property p_rresp_valid_code;
    @cb RVALID |-> (RRESP == 2'b00 || RRESP == 2'b10);
  endproperty
  assert_rresp_valid_code: assert property (p_rresp_valid_code)
    else $error("[SVA ERROR] RRESP returned invalid encoding (must be 2'b00 or 2'b10)");

endmodule