package RvCohTile;

import Vector::*;
import CohIf::*;
import MemIf::*;
import RegIf::*;
import SocketAbi::*;

// BSV CoreSocketC wrapper providing CohBus + MMIO + DMI + 3-slot RoCC tile boundary.
interface RvCohTileIfc#(numeric type aw, numeric type dw, numeric type iw, numeric type xlen);
  interface CoreSocketC#(aw, dw, iw, xlen) socket;
  (* always_ready *) method Bool           tileActive;
endinterface

module mkRvCohTile(RvCohTileIfc#(aw, dw, iw, xlen));
  Reg#(Bool) irqR <- mkReg(False);
  Reg#(Bool) actR <- mkReg(True);

  function RoccSlotIfc#(aw, xlen) mkIdleRocc();
    return (interface RoccSlotIfc;
      method Bool cmdValid = False;
      method RoccCmd#(xlen) cmd = RoccCmd { inst: 0, rs1: 0, rs2: 0, rd: 0, xd: False, xs1: False, xs2: False };
      method Action cmdReady(Bool r); noAction; endmethod
      method Action resp(Bool v, RoccResp#(xlen) r); noAction; endmethod
      method Action busy(Bool b); noAction; endmethod
      method Action interrupt(Bool irq); noAction; endmethod
    endinterface);
  endfunction

  interface CoreSocketC socket;
    interface MemManager mmio;
      method Bool valid = False;
      method MemReq#(aw, dw, iw) req = defaultMemReq(0, False, 0, 0);
      method Action ready(Bool r); noAction; endmethod
      method Action resp(Bool v, MemRsp#(dw, iw) x); noAction; endmethod
    endinterface
    interface CohManager coh;
      method Bool acqValid = False;
      method CohAcquire#(aw, iw) acq = CohAcquire { addr: 0, fromPerm: PermNone, toPerm: PermNone, srcId: 0, dirty: False };
      method Action acqReady(Bool r); noAction; endmethod
      method Action probe(Bool v, CohProbe#(aw, iw) p); noAction; endmethod
      method Bool probeReady = True;
      method Bool relValid = False;
      method CohRelease#(aw, dw, iw) rel = CohRelease { addr: 0, fromPerm: PermNone, toPerm: PermNone, data: 0, hasData: False, srcId: 0 };
      method Action relReady(Bool r); noAction; endmethod
      method Action grant(Bool v, CohGrant#(dw, iw) g); noAction; endmethod
      method Bool grantAckValid = False;
      method CohGrantAck#(iw) grantAck = CohGrantAck { sinkId: 0 };
    endinterface
    interface RegTarget dbg;
      method Action req(Bool valid, RegReq#(12, dw) r); noAction; endmethod
      method Bool ready = True;
      method Bool rspValid = False;
      method RegRsp#(dw) rsp = regOk(0);
    endinterface
    interface custom = replicate(mkIdleRocc());
    method Action extIrq(Bool irq); irqR <= irq; endmethod
  endinterface
  method Bool tileActive = actR;
endmodule

endpackage
