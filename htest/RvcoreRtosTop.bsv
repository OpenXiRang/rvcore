package RvcoreRtosTop;
import Hart::*;
(* synthesize *)
(* default_clock_osc = "clk", default_reset = "rst_n" *)
module mkRvcoreRtosTop(HartIfc#(12, 32));
  let m <- mkHart(HartCfg {
    mul: True, amo: False, smode: False, mmu: False,
    rvfi: False, imsic: False, zicbom: False, sdtrig: False, pma: False
  });
  return m;
endmodule
endpackage
