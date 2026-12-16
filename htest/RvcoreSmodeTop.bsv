package RvcoreSmodeTop;
import Hart::*;
(* synthesize *)
(* default_clock_osc = "clk", default_reset = "rst_n" *)
module mkRvcoreSmodeTop(HartIfc#(12, 32));
  let m <- mkHart(HartCfg {
    mul: True, amo: True, smode: True, mmu: True,
    rvfi: False, imsic: False, zicbom: True, sdtrig: True, pma: True
  });
  return m;
endmodule
endpackage
