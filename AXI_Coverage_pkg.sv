package AXI_Coverage_pkg;

  import addr_type_e_pkg     ::*;
  import operation_e_pkg     ::*;
  import axi_response_e_pkg  ::*;
  import AXI_Transaction_pkg ::*;

  class AXI_Coverage;

    AXI_Transaction txn;

    /*====================================================================================================*/
    /*                                        Covergroup Definition                                       */
    /*====================================================================================================*/
    covergroup axi_cg;
      option.per_instance = 1;

      // 1. Operation Type Coverage
      cp_operation: coverpoint txn.operation {
        bins WRITE_OP = {WRITE};
        bins READ_OP  = {READ};
      }

      // 2. Address Classification Coverage
      cp_addr_type: coverpoint txn.addr_type {
        bins VALID_ADDR        = {VALID_ADDR};
        bins OUT_OF_RANGE_ADDR = {OUT_OF_RANGE_ADDR};
        bins CROSS_4KB_ADDR    = {CROSS_4KB_ADDR};
      }

      // 3. Write Burst Length Coverage (AWLEN)
      cp_awlen: coverpoint txn.AWLEN {
        bins single_beat = {0};
        bins short_burst = {[1:15]};
        bins med_burst   = {[16:31]};
        bins long_burst  = {[32:63]};
      }

      // 4. Read Burst Length Coverage (ARLEN)
      cp_arlen: coverpoint txn.ARLEN {
        bins single_beat = {0};
        bins short_burst = {[1:3]};
        bins med_burst   = {[4:15]};
        bins long_burst  = {[16:255]};
      }

      // 5. Write Response Coverage
      cp_bresp: coverpoint txn.BRESP {
        bins OKAY   = {2'b00};
        bins SLVERR = {2'b10};
      }

      /*====================================================================================================*/
      /*                                           Cross Coverage                                           */
      /*====================================================================================================*/
      
      // Operation vs. Address Type Cross
      cross_op_addr: cross cp_operation, cp_addr_type;

      // Write Burst Length vs. Address Classification Cross
      cross_awlen_addr: cross cp_operation, cp_awlen, cp_addr_type {
        ignore_bins ignore_reads = binsof(cp_operation) intersect {READ};
      }

      // Read Burst Length vs. Address Classification Cross
      cross_arlen_addr: cross cp_operation, cp_arlen, cp_addr_type {
        ignore_bins ignore_writes = binsof(cp_operation) intersect {WRITE};
      }

      // Address Type vs. Write Response Cross
      cross_bresp_addr: cross cp_operation, cp_bresp, cp_addr_type {
        // 1. Ignore READ operations (BRESP only applies to WRITE)
        ignore_bins ignore_reads = binsof(cp_operation) intersect {READ};
    
        // 2. Ignore impossible combinations (Valid Address + Error Response)
        ignore_bins valid_with_slverr = binsof(cp_addr_type) intersect {VALID_ADDR} && binsof(cp_bresp) intersect {2'b10};

        // 3. Ignore impossible combinations (Invalid Address + OKAY Response)
        ignore_bins invalid_with_okay = binsof(cp_addr_type) intersect {OUT_OF_RANGE_ADDR, CROSS_4KB_ADDR} && binsof(cp_bresp) intersect {2'b00};
      }

    endgroup

    /*====================================================================================================*/
    /*                                            Methods                                                 */
    /*====================================================================================================*/
    function new();
      axi_cg = new();
    endfunction

    function void sample(AXI_Transaction txn);
      this.txn = txn;
      axi_cg.sample();
    endfunction

  endclass

endpackage
