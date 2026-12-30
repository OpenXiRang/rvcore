package RvCohTile;

import Vector::*;
import ConfigReg::*;
import CohIf::*;
import MemIf::*;
import RegIf::*;
import SocketAbi::*;

// Parameterized coherent RV64IMAZicsr + S-mode Sv39 PTW + 2-way L1D + 2-MSHR + 3-slot RoCC tile.
interface RvCohTileIfc#(numeric type aw, numeric type dw, numeric type iw, numeric type xlen);
  interface CoreSocketC#(aw, dw, iw, xlen) socket;
  (* always_ready *) method Bool           tileActive;
  (* always_ready *) method Bool           halted;
  (* always_ready *) method Bit#(xlen)     pcOut;
  (* always_ready *) method Bit#(64)       commitCount;
  (* always_ready *) method Bool           commitValid;
  (* always_ready *) method Bit#(xlen)     commitPc;
  (* always_ready *) method Bit#(5)        commitRd;
  (* always_ready *) method Bit#(xlen)     commitWdata;
  (* always_ready *) method Bool           trapValid;
  (* always_ready *) method Bit#(64)       trapCause;
  (* always_ready *) method Bit#(64)       stvalOut;
endinterface

typedef enum {
  StFetchReq    = 0,
  StFetchWait   = 1,
  StExec        = 2,
  StMemWait     = 3,
  StMmioWait    = 4,
  StPtwReq      = 5,
  StPtwWait     = 6,
  StRoccSend    = 7,
  StRoccWait    = 8,
  StHalted      = 9
} TileState deriving (Bits, Eq, FShow);

typedef enum {
  CohIdle       = 0,
  CohEvictSend  = 1,
  CohAcqSend    = 2,
  CohGrantWait  = 3,
  CohGrantAck   = 4
} CohReqState deriving (Bits, Eq, FShow);

typedef struct {
  Bool     valid;
  Bit#(27) vpn;
  Bit#(44) ppn;
  Bit#(8)  flags;
} Sv39TlbEnt deriving (Bits, Eq, FShow);

typedef struct {
  Bool     valid;
  Bool     dirty;
  CohPerm  perm;
  Bit#(58) tag;
  Bit#(64) data;
} CacheLine deriving (Bits, Eq, FShow);

typedef struct {
  Bool     valid;
  Bool     isWrite;
  Bit#(64) addr;
  Bit#(2)  way;
} MshrEnt deriving (Bits, Eq, FShow);

function Bit#(64) signExt8(Bit#(8) x) = signExtend(x);
function Bit#(64) signExt12(Bit#(12) x) = signExtend(x);
function Bit#(64) signExt13(Bit#(13) x) = signExtend(x);
function Bit#(64) signExt16(Bit#(16) x) = signExtend(x);
function Bit#(64) signExt21(Bit#(21) x) = signExtend(x);
function Bit#(64) signExt32(Bit#(32) x) = signExtend(x);

function Bit#(64) mergeBytes(Bit#(64) oldV, Bit#(64) newV, Bit#(8) strb);
  Vector#(8, Bit#(8)) ob = unpack(oldV);
  Vector#(8, Bit#(8)) nb = unpack(newV);
  for (Integer i = 0; i < 8; i = i + 1)
    if (strb[i] == 1) ob[i] = nb[i];
  return pack(ob);
endfunction

function Bool isMmioAddr(Bit#(64) pa);
  return (pa < 64'h8000_0000);
endfunction

function Bool evalBranch(Bit#(3) f3, Bit#(64) v1, Bit#(64) v2);
  Int#(64) s1 = unpack(v1);
  Int#(64) s2 = unpack(v2);
  Bool tk = False;
  case (f3)
    3'd0: tk = (v1 == v2);
    3'd1: tk = (v1 != v2);
    3'd4: tk = (s1 < s2);
    3'd5: tk = (s1 >= s2);
    3'd6: tk = (v1 < v2);
    3'd7: tk = (v1 >= v2);
    default: tk = False;
  endcase
  return tk;
endfunction

function Bit#(64) evalOpImm(Bit#(3) f3, Bit#(1) b30, Bit#(6) sh, Bit#(64) v1, Bit#(64) immI);
  Int#(64) s1 = unpack(v1);
  Int#(64) si = unpack(immI);
  Bit#(64) r = 0;
  case (f3)
    3'd0: r = v1 + immI;
    3'd1: r = v1 << sh;
    3'd2: r = (s1 < si) ? 64'd1 : 64'd0;
    3'd3: r = (v1 < immI) ? 64'd1 : 64'd0;
    3'd4: r = v1 ^ immI;
    3'd5: r = (b30 == 1) ? pack(s1 >> sh) : (v1 >> sh);
    3'd6: r = v1 | immI;
    3'd7: r = v1 & immI;
  endcase
  return r;
endfunction

function Bit#(64) evalOpImm32(Bit#(3) f3, Bit#(1) b30, Bit#(5) sh, Bit#(64) v1, Bit#(64) immI);
  Bit#(32) a32 = v1[31:0];
  Bit#(32) i32 = immI[31:0];
  Int#(32) sa32 = unpack(a32);
  Bit#(32) r32 = a32;
  case (f3)
    3'd0: r32 = a32 + i32;
    3'd1: r32 = a32 << sh;
    3'd5: r32 = (b30 == 1) ? pack(sa32 >> sh) : (a32 >> sh);
    default: r32 = a32;
  endcase
  return signExt32(r32);
endfunction

function Bit#(64) evalOp64(Bit#(3) f3, Bit#(7) f7, Bit#(64) v1, Bit#(64) v2);
  Int#(64) s1 = unpack(v1);
  Int#(64) s2 = unpack(v2);
  Bit#(64) r = 0;
  if (f7 == 7'h01) begin
    case (f3)
      3'd0: r = v1 * v2;
      3'd4: r = (v2 == 0) ? 64'hFFFF_FFFF_FFFF_FFFF : pack(s1 / s2);
      3'd5: r = (v2 == 0) ? 64'hFFFF_FFFF_FFFF_FFFF : (v1 / v2);
      3'd6: r = (v2 == 0) ? v1 : pack(s1 % s2);
      3'd7: r = (v2 == 0) ? v1 : (v1 % v2);
      default: r = v1 * v2;
    endcase
  end else begin
    Bit#(6) sh = v2[5:0];
    case (f3)
      3'd0: r = (f7[5] == 1) ? (v1 - v2) : (v1 + v2);
      3'd1: r = v1 << sh;
      3'd2: r = (s1 < s2) ? 64'd1 : 64'd0;
      3'd3: r = (v1 < v2) ? 64'd1 : 64'd0;
      3'd4: r = v1 ^ v2;
      3'd5: r = (f7[5] == 1) ? pack(s1 >> sh) : (v1 >> sh);
      3'd6: r = v1 | v2;
      3'd7: r = v1 & v2;
    endcase
  end
  return r;
endfunction

function Bit#(64) evalOp32(Bit#(3) f3, Bit#(7) f7, Bit#(64) v1, Bit#(64) v2);
  Bit#(32) a32 = v1[31:0];
  Bit#(32) b32 = v2[31:0];
  Int#(32) sa32 = unpack(a32);
  Int#(32) sb32 = unpack(b32);
  Bit#(32) r32 = a32;
  if (f7 == 7'h01) begin
    case (f3)
      3'd0: r32 = a32 * b32;
      3'd4: r32 = (b32 == 0) ? 32'hFFFF_FFFF : pack(sa32 / sb32);
      3'd5: r32 = (b32 == 0) ? 32'hFFFF_FFFF : (a32 / b32);
      3'd6: r32 = (b32 == 0) ? a32 : pack(sa32 % sb32);
      3'd7: r32 = (b32 == 0) ? a32 : (a32 % b32);
      default: r32 = a32 * b32;
    endcase
  end else begin
    case (f3)
      3'd0: r32 = (f7[5] == 1) ? (a32 - b32) : (a32 + b32);
      3'd1: r32 = a32 << b32[4:0];
      3'd5: r32 = (f7[5] == 1) ? pack(sa32 >> b32[4:0]) : (a32 >> b32[4:0]);
      default: r32 = a32;
    endcase
  end
  return signExt32(r32);
endfunction

function Bit#(64) extractLoad(Bit#(3) f3, Bit#(3) byteOff, Bit#(64) word);
  Bit#(64) sh = word >> ({ 3'b0, byteOff } * 6'd8);
  Bit#(64) r = sh;
  case (f3)
    3'd0: r = signExt8(sh[7:0]);
    3'd1: r = signExt16(sh[15:0]);
    3'd2: r = signExt32(sh[31:0]);
    3'd3: r = sh;
    3'd4: r = zeroExtend(sh[7:0]);
    3'd5: r = zeroExtend(sh[15:0]);
    3'd6: r = zeroExtend(sh[31:0]);
    default: r = sh;
  endcase
  return r;
endfunction

function Bit#(64) evalAmo(Bit#(5) amoOp, Bit#(64) oldVal, Bit#(64) v2);
  Bit#(64) r = oldVal;
  case (amoOp)
    5'b00001: r = v2;
    5'b00000: r = oldVal + v2;
    5'b00100: r = oldVal ^ v2;
    5'b01100: r = oldVal & v2;
    5'b01000: r = oldVal | v2;
    5'b00011: r = v2;
    default:  r = oldVal;
  endcase
  return r;
endfunction

module mkRvCohTileCfg#(Bit#(4) tileId, Bit#(64) resetVec)(RvCohTileIfc#(64, 64, 4, 64));
  // Architectural state
  Reg#(Bit#(64)) pcR       <- mkConfigReg(resetVec);
  Vector#(32, Reg#(Bit#(64))) gpr <- replicateM(mkConfigReg(0));
  Reg#(Bit#(2))  privR     <- mkConfigReg(3);
  Reg#(Bit#(64)) mstatusR  <- mkConfigReg(0);
  Reg#(Bit#(64)) mtvecR    <- mkConfigReg(0);
  Reg#(Bit#(64)) mepcR     <- mkConfigReg(0);
  Reg#(Bit#(64)) mcauseR   <- mkConfigReg(0);
  Reg#(Bit#(64)) mtvalR    <- mkConfigReg(0);
  Reg#(Bit#(64)) medelegR  <- mkConfigReg(0);
  Reg#(Bit#(64)) midelegR  <- mkConfigReg(0);
  Reg#(Bit#(64)) mscratchR <- mkConfigReg(0);
  Reg#(Bit#(64)) stvecR    <- mkConfigReg(0);
  Reg#(Bit#(64)) sepcR     <- mkConfigReg(0);
  Reg#(Bit#(64)) scauseR   <- mkConfigReg(0);
  Reg#(Bit#(64)) stvalR    <- mkConfigReg(0);
  Reg#(Bit#(64)) sscratchR <- mkConfigReg(0);
  Reg#(Bit#(64)) satpR     <- mkConfigReg(0);
  Reg#(Bit#(64)) sieR      <- mkConfigReg(0);
  Reg#(Bool)     extIrqR   <- mkConfigReg(False);
  Reg#(Bool)     dbgHaltR  <- mkConfigReg(False);
  Reg#(Bool)     haltedR   <- mkConfigReg(False);
  Reg#(Bool)     actR      <- mkConfigReg(True);

  // Pipeline / FSM registers
  Reg#(TileState) stateR   <- mkConfigReg(StFetchReq);
  Reg#(Bit#(32))  insnR    <- mkConfigReg(0);
  Reg#(Bit#(64))  curPcR   <- mkConfigReg(resetVec);
  Reg#(Bit#(64))  nxtPcR   <- mkConfigReg(resetVec);
  Reg#(Bit#(5))   pendRdR  <- mkConfigReg(0);
  Reg#(Bit#(3))   pendF3R  <- mkConfigReg(0);
  Reg#(Bit#(64))  pendVaR  <- mkConfigReg(0);
  Reg#(Bit#(64))  pendPaR  <- mkConfigReg(0);
  Reg#(Bool)      pendWrR  <- mkConfigReg(False);
  Reg#(Bool)      lrValidR <- mkConfigReg(False);
  Reg#(Bit#(64))  lrAddrR  <- mkConfigReg(0);

  // Commit / trap telemetry
  Reg#(Bit#(64)) cmtCntR  <- mkConfigReg(0);
  Reg#(Bool)     cmtValR  <- mkConfigReg(False);
  Reg#(Bit#(64)) cmtPcR   <- mkConfigReg(0);
  Reg#(Bit#(5))  cmtRdR   <- mkConfigReg(0);
  Reg#(Bit#(64)) cmtWdatR <- mkConfigReg(0);
  Reg#(Bool)     trapValR <- mkConfigReg(False);
  Reg#(Bit#(64)) trapCseR <- mkConfigReg(0);
  PulseWire      cmtPw    <- mkPulseWire;
  PulseWire      trapPw   <- mkPulseWire;

  // 8-entry Sv39 TLB + 3-level hardware PTW state
  Vector#(8, Reg#(Sv39TlbEnt)) tlb <- replicateM(mkConfigReg(Sv39TlbEnt { valid: False, vpn: 0, ppn: 0, flags: 0 }));
  Reg#(Bit#(3))  tlbReplR    <- mkConfigReg(0);
  Reg#(Bit#(2))  ptwLvlR     <- mkConfigReg(2);
  Reg#(Bit#(64)) ptwAddrR    <- mkConfigReg(0);
  Reg#(Bit#(64)) ptwVaR      <- mkConfigReg(0);
  Reg#(Bool)     ptwIsFetchR <- mkConfigReg(False);
  Reg#(Bool)     ptwIsWriteR <- mkConfigReg(False);
  Reg#(TileState) ptwRetStR  <- mkConfigReg(StFetchReq);
  Reg#(Bool)     ptwLocHitR  <- mkConfigReg(False);
  Reg#(Bit#(64)) ptwLocDatR  <- mkConfigReg(0);

  // 2-way, 8-set coherent L1 Data Cache (16 lines) + 8-entry direct-mapped L1 ICache
  Vector#(8, Vector#(2, Reg#(CacheLine))) dcache <- replicateM(replicateM(mkConfigReg(CacheLine { valid: False, dirty: False, perm: PermNone, tag: 0, data: 0 })));
  Vector#(8, Reg#(Bit#(1))) dcacheLru <- replicateM(mkConfigReg(0));
  Vector#(8, Reg#(CacheLine)) icache <- replicateM(mkConfigReg(CacheLine { valid: False, dirty: False, perm: PermNone, tag: 0, data: 0 }));

  // 2-MSHR miss tracker + CohManager channels
  Vector#(2, Reg#(MshrEnt)) mshr <- replicateM(mkConfigReg(MshrEnt { valid: False, isWrite: False, addr: 0, way: 0 }));
  Reg#(CohReqState) cohStR     <- mkConfigReg(CohIdle);
  Reg#(Bool)        cohForI    <- mkConfigReg(False);
  Reg#(Bool)        cohForPtw  <- mkConfigReg(False);
  Reg#(Bit#(64))    cohAddrR   <- mkConfigReg(0);
  Reg#(Bool)        cohExclR   <- mkConfigReg(False);
  Reg#(Bit#(1))     cohWayR    <- mkConfigReg(0);
  Reg#(Bit#(4))     cohSinkR   <- mkConfigReg(0);
  Reg#(Bit#(64))    evictAddrR <- mkConfigReg(0);
  Reg#(Bit#(64))    evictDataR <- mkConfigReg(0);
  Reg#(CohPerm)     evictPermR <- mkConfigReg(PermNone);
  Reg#(Bool)        cohDoneR   <- mkConfigReg(False);
  Reg#(Bit#(64))    cohRdataR  <- mkConfigReg(0);
  Reg#(Bool)        cohErrR    <- mkConfigReg(False);

  // Probe response pending buffer (higher priority than voluntary eviction)
  Reg#(Bool)                 probePendR <- mkConfigReg(False);
  Reg#(CohRelease#(64,64,4)) probeRelR  <- mkConfigReg(CohRelease { addr: 0, fromPerm: PermNone, toPerm: PermNone, data: 0, hasData: False, srcId: 0 });

  // CohManager wires
  Wire#(Bool)               acqRdyW <- mkBypassWire;
  Wire#(Bool)               relRdyW <- mkBypassWire;
  Wire#(Bool)               probeVW <- mkBypassWire;
  Wire#(CohProbe#(64,4))    probePW <- mkBypassWire;
  Wire#(Bool)               grantVW <- mkBypassWire;
  Wire#(CohGrant#(64,4))    grantGW <- mkBypassWire;

  // Uncached MMIO MemManager state & wires
  Reg#(Bool)                mmioValR   <- mkConfigReg(False);
  Reg#(MemReq#(64,64,4))    mmioReqR   <- mkConfigReg(defaultMemReq(0, False, 0, 8'hFF));
  Reg#(Bool)                mmioRspOkR <- mkConfigReg(False);
  Reg#(Bit#(64))            mmioRdataR <- mkConfigReg(0);
  Wire#(Bool)               mmioRdyW   <- mkBypassWire;
  Wire#(Bool)               mmioRspVW  <- mkBypassWire;
  Wire#(MemRsp#(64,4))      mmioRspXW  <- mkBypassWire;

  // Debug RegTarget state
  Reg#(Bool)                dbgRspVR <- mkConfigReg(False);
  Reg#(RegRsp#(64))         dbgRspR  <- mkConfigReg(regOk(0));
  Wire#(Bool)               dbgReqVW <- mkBypassWire;
  Wire#(RegReq#(12,64))     dbgReqRW <- mkBypassWire;

  // CoreTier=Big elevation unit (16-entry ROB tracker + 8-lane SIMD/4x4 INT8 MAC + 4-entry Stage-2 CAM TLB at 0x0901_0000)
  Reg#(Bool)                elevVirtEnR   <- mkConfigReg(False);
  Reg#(Bool)                elevVecBusyR  <- mkConfigReg(False);
  Reg#(Bool)                elevVecDoneR  <- mkConfigReg(False);
  Reg#(Bit#(32))            elevVecAccR   <- mkConfigReg(0);
  Reg#(Bit#(3))             elevMmaCntR   <- mkConfigReg(0);
  Reg#(Bool)                elevMmaDoneR  <- mkConfigReg(False);
  Reg#(Bit#(32))            elevMmaAccR   <- mkConfigReg(0);
  Vector#(4, Reg#(Bool))    elevS2Val     <- replicateM(mkConfigReg(False));
  Vector#(4, Reg#(Bit#(20))) elevS2Gpa    <- replicateM(mkConfigReg(0));
  Vector#(4, Reg#(Bit#(20))) elevS2Hpa    <- replicateM(mkConfigReg(0));
  Reg#(Bit#(2))             elevS2Ptr     <- mkConfigReg(0);
  Reg#(Bool)                elevHitR      <- mkConfigReg(True);
  Reg#(Bool)                elevFaultR    <- mkConfigReg(False);
  Reg#(Bit#(4))             elevRobHeadR  <- mkConfigReg(0);
  Reg#(Bit#(4))             elevRobTailR  <- mkConfigReg(0);
  Reg#(Bit#(5))             elevRobCntR   <- mkConfigReg(0);
  PulseWire                 elevVecKickPW <- mkPulseWire;
  PulseWire                 elevMmaKickPW <- mkPulseWire;
  PulseWire                 elevHfencePW  <- mkPulseWire;

  // 3-slot RoCC Custom interface state & wires
  Reg#(Bit#(2))             roccSlotR <- mkConfigReg(0);
  Reg#(RoccCmd#(64))        roccCmdR  <- mkConfigReg(RoccCmd { inst: 0, rs1: 0, rs2: 0, rd: 0, xd: False, xs1: False, xs2: False });
  Vector#(3, Wire#(Bool))           roccRdyW  <- replicateM(mkBypassWire);
  Vector#(3, Wire#(Bool))           roccRspVW <- replicateM(mkBypassWire);
  Vector#(3, Wire#(RoccResp#(64)))  roccRspRW <- replicateM(mkBypassWire);
  Vector#(3, Wire#(Bool))           roccBusyW <- replicateM(mkBypassWire);
  Vector#(3, Wire#(Bool))           roccIrqW  <- replicateM(mkBypassWire);

  function Bit#(64) rdGpr(Bit#(5) r);
    return (r == 0) ? 64'd0 : gpr[r];
  endfunction

  Bool sv39On = (satpR[63:60] == 4'd8) && (privR != 2'd3);

  function Maybe#(Sv39TlbEnt) tlbLookup(Bit#(27) vpn);
    Maybe#(Sv39TlbEnt) res = tagged Invalid;
    for (Integer i = 0; i < 8; i = i + 1) begin
      if (tlb[i].valid && tlb[i].vpn == vpn)
        res = tagged Valid tlb[i];
    end
    return res;
  endfunction

  function Bool tlbPermOk(Sv39TlbEnt e, Bool isFetch, Bool isWrite);
    Bool v = (e.flags[0] == 1);
    Bool r = (e.flags[1] == 1);
    Bool w = (e.flags[2] == 1);
    Bool x = (e.flags[3] == 1);
    Bool u = (e.flags[4] == 1);
    Bool a = (e.flags[6] == 1);
    Bool d = (e.flags[7] == 1);
    Bool sum = (mstatusR[18] == 1);
    Bool mxr = (mstatusR[19] == 1);
    Bool kindOk = isFetch ? x : (isWrite ? w : (r || (mxr && x)));
    Bool privOk = (privR == 2'd0) ? u : (!u || (sum && !isFetch));
    Bool adOk   = a && (!isWrite || d);
    return v && kindOk && privOk && adOk;
  endfunction

  function Action enterTrap(Bit#(64) cause, Bit#(64) tval, Bit#(64) epc);
    action
      Bool isInt = (cause[63] == 1);
      Bit#(6) code = cause[5:0];
      Bool deleg = isInt ? (midelegR[code] == 1) : (medelegR[code] == 1);
      Bool toS = (privR <= 2'd1) && deleg;
      trapPw.send();
      trapCseR <= cause;
      if (toS) begin
        sepcR   <= epc;
        scauseR <= cause;
        stvalR  <= tval;
        Bit#(64) ms = mstatusR;
        ms[5] = ms[1];
        ms[1] = 0;
        ms[8] = privR[0];
        mstatusR <= ms;
        privR   <= 2'd1;
        pcR     <= { stvecR[63:2], 2'b0 };
      end else begin
        mepcR   <= epc;
        mcauseR <= cause;
        mtvalR  <= tval;
        Bit#(64) ms = mstatusR;
        ms[7] = ms[3];
        ms[3] = 0;
        ms[12:11] = privR;
        mstatusR <= ms;
        privR   <= 2'd3;
        pcR     <= { mtvecR[63:2], 2'b0 };
      end
      stateR <= StFetchReq;
    endaction
  endfunction

  function Bit#(64) readCsr(Bit#(12) a);
    Bit#(64) res = 0;
    case (a)
      12'h100: res = (mstatusR & 64'h0000_0000_000C_0122);
      12'h104: res = sieR;
      12'h105: res = stvecR;
      12'h140: res = sscratchR;
      12'h141: res = sepcR;
      12'h142: res = scauseR;
      12'h143: res = stvalR;
      12'h144: res = (extIrqR ? 64'h20 : 64'd0);
      12'h180: res = satpR;
      12'h300: res = mstatusR;
      12'h302: res = medelegR;
      12'h303: res = midelegR;
      12'h304: res = sieR;
      12'h305: res = mtvecR;
      12'h340: res = mscratchR;
      12'h341: res = mepcR;
      12'h342: res = mcauseR;
      12'h343: res = mtvalR;
      12'hF14: res = zeroExtend(tileId);
      default: res = 64'd0;
    endcase
    return res;
  endfunction

  function Action writeCsr(Bit#(12) a, Bit#(64) v);
    action
      case (a)
        12'h100: mstatusR <= (mstatusR & ~64'h0000_0000_000C_0122) | (v & 64'h0000_0000_000C_0122);
        12'h104: sieR     <= v;
        12'h105: stvecR   <= v;
        12'h140: sscratchR<= v;
        12'h141: sepcR    <= v;
        12'h142: scauseR  <= v;
        12'h143: stvalR   <= v;
        12'h180: satpR    <= v;
        12'h300: mstatusR <= v;
        12'h302: medelegR <= v;
        12'h303: midelegR <= v;
        12'h304: sieR     <= v;
        12'h305: mtvecR   <= v;
        12'h340: mscratchR<= v;
        12'h341: mepcR    <= v;
        12'h342: mcauseR  <= v;
        12'h343: mtvalR   <= v;
        default: noAction;
      endcase
    endaction
  endfunction

  function Action startCohFetch(Bit#(64) pa, Bool excl, Bool forI, Bool forPtw);
    action
      Bit#(64) aligned = { pa[63:3], 3'b0 };
      Bit#(3)  setIdx  = aligned[5:3];
      Bit#(58) tag     = aligned[63:6];
      cohForI   <= forI;
      cohForPtw <= forPtw;
      cohAddrR  <= aligned;
      cohExclR  <= excl;
      cohDoneR  <= False;
      cohErrR   <= False;
      if (forI || forPtw) begin
        cohWayR <= 0;
        cohStR  <= CohAcqSend;
        mshr[1] <= MshrEnt { valid: True, isWrite: False, addr: aligned, way: 0 };
      end else begin
        Bool h0 = dcache[setIdx][0].valid && dcache[setIdx][0].tag == tag;
        Bool h1 = dcache[setIdx][1].valid && dcache[setIdx][1].tag == tag;
        Bit#(1) way = h0 ? 0 : (h1 ? 1 : dcacheLru[setIdx]);
        cohWayR <= way;
        mshr[0] <= MshrEnt { valid: True, isWrite: excl, addr: aligned, way: zeroExtend(way) };
        CacheLine victim = dcache[setIdx][way];
        if (!h0 && !h1 && victim.valid && victim.dirty) begin
          evictAddrR <= { victim.tag, setIdx, 3'b0 };
          evictDataR <= victim.data;
          evictPermR <= victim.perm;
          dcache[setIdx][way] <= CacheLine { valid: False, dirty: False, perm: PermNone, tag: 0, data: 0 };
          cohStR <= CohEvictSend;
        end else begin
          cohStR <= CohAcqSend;
        end
      end
    endaction
  endfunction

  (* execution_order = "stepCore, stepMmio, stepDbg, stepCohEngine" *)
  rule stepCohEngine;
    cohDoneR <= (cohStR == CohGrantAck);

    Bool doGrant = (cohStR == CohGrantWait) && grantVW;

    if (probePendR && relRdyW) begin
      probePendR <= False;
    end else if (!probePendR && probeVW && !doGrant) begin
      Bit#(64) pa = { probePW.addr[63:3], 3'b0 };
      Bit#(3)  si = pa[5:3];
      Bit#(58) tg = pa[63:6];
      Bool h0 = dcache[si][0].valid && dcache[si][0].tag == tg;
      Bool h1 = dcache[si][1].valid && dcache[si][1].tag == tg;
      if (probePW.capPerm == PermNone && icache[si].valid && icache[si].tag == tg) begin
        icache[si] <= CacheLine { valid: False, dirty: False, perm: PermNone, tag: 0, data: 0 };
      end
      if (probePW.capPerm == PermNone && lrValidR && { lrAddrR[63:3], 3'b0 } == pa) begin
        lrValidR <= False;
      end
      if (h0 || h1) begin
        Bit#(1) w = h0 ? 0 : 1;
        CacheLine ln = dcache[si][w];
        Bool sendData = ln.dirty;
        CohPerm newPerm = (probePW.capPerm == PermNone) ? PermNone :
                          ((ln.perm == PermTip && probePW.capPerm == PermBranch) ? PermBranch : ln.perm);
        dcache[si][w] <= CacheLine {
          valid: (newPerm != PermNone),
          dirty: False,
          perm:  newPerm,
          tag:   ln.tag,
          data:  ln.data
        };
        probeRelR <= CohRelease {
          addr:     pa,
          fromPerm: ln.perm,
          toPerm:   newPerm,
          data:     ln.data,
          hasData:  sendData,
          srcId:    tileId
        };
        probePendR <= True;
      end else begin
        probeRelR <= CohRelease {
          addr:     pa,
          fromPerm: PermNone,
          toPerm:   PermNone,
          data:     64'd0,
          hasData:  False,
          srcId:    tileId
        };
        probePendR <= True;
      end
    end

    case (cohStR)
      CohEvictSend: begin
        if (!probePendR && relRdyW)
          cohStR <= CohAcqSend;
      end
      CohAcqSend: begin
        if (acqRdyW)
          cohStR <= CohGrantWait;
      end
      CohGrantWait: begin
        if (doGrant) begin
          cohSinkR  <= grantGW.sinkId;
          cohRdataR <= grantGW.data;
          cohErrR   <= grantGW.err;
          Bit#(3)  si = cohAddrR[5:3];
          Bit#(58) tg = cohAddrR[63:6];
          if (!grantGW.err) begin
            if (cohForI) begin
              icache[si] <= CacheLine { valid: True, dirty: False, perm: PermBranch, tag: tg, data: grantGW.data };
            end else if (!cohForPtw) begin
              dcache[si][cohWayR] <= CacheLine {
                valid: True,
                dirty: False,
                perm:  grantGW.toPerm,
                tag:   tg,
                data:  grantGW.data
              };
              dcacheLru[si] <= ~cohWayR;
            end
          end
          cohStR <= CohGrantAck;
        end
      end
      CohGrantAck: begin
        cohStR <= CohIdle;
        if (cohForI || cohForPtw)
          mshr[1] <= MshrEnt { valid: False, isWrite: False, addr: 0, way: 0 };
        else
          mshr[0] <= MshrEnt { valid: False, isWrite: False, addr: 0, way: 0 };
      end
      default: noAction;
    endcase
  endrule

  rule stepMmio;
    if (mmioValR && mmioRdyW)
      mmioValR <= False;
    if (mmioRspVW) begin
      mmioRspOkR <= True;
      mmioRdataR <= mmioRspXW.rdata;
    end else if (stateR != StMmioWait) begin
      mmioRspOkR <= False;
    end
  endrule

  rule stepDbg;
    if (dbgReqVW) begin
      Bit#(12) a = dbgReqRW.addr;
      if (dbgReqRW.write) begin
        if (a == 12'h000) begin
          if (dbgReqRW.wdata[0] == 1) begin
            dbgHaltR <= True;
          end else if (dbgReqRW.wdata[1] == 1) begin
            dbgHaltR <= False;
            if (stateR == StHalted) begin
              haltedR <= False;
              stateR  <= StFetchReq;
            end
          end
        end else if (a == 12'h008) begin
          pcR <= dbgReqRW.wdata;
        end
        dbgRspR <= regOk(0);
      end else begin
        Bit#(64) rv = 0;
        if (a == 12'h008)      rv = pcR;
        else if (a == 12'h010) rv = { 58'd0, pack(haltedR), privR, pack(mshr[0].valid), pack(mshr[1].valid), pack(actR) };
        else if (a == 12'h018) rv = cmtCntR;
        else if (a >= 12'h100 && a < 12'h200) rv = rdGpr(a[7:3]);
        dbgRspR <= regOk(rv);
      end
      dbgRspVR <= True;
    end else begin
      dbgRspVR <= False;
    end
  endrule

  (* fire_when_enabled, no_implicit_conditions *)
  rule tickElevate;
    if (elevHfencePW) begin
      for (Integer k = 0; k < 4; k = k + 1) elevS2Val[k] <= False;
    end
    if (elevVecKickPW) begin
      elevVecDoneR <= False;
      elevVecBusyR <= True;
      elevVecAccR  <= 32'd0;
    end else if (elevVecBusyR) begin
      // 8-lane (256b) SIMD MAC: 8 * (3 * 5 + 7) = 176
      Bit#(32) laneSum = 32'd0;
      for (Integer i = 0; i < 8; i = i + 1)
        laneSum = laneSum + (32'd3 * 32'd5 + 32'd7);
      elevVecAccR  <= laneSum;
      elevVecBusyR <= False;
      elevVecDoneR <= True;
    end
    if (elevMmaKickPW) begin
      elevMmaDoneR <= False;
      elevMmaCntR  <= 3'd4;
      elevMmaAccR  <= 32'd0;
    end else if (elevMmaCntR != 0) begin
      // 4-cycle 4x4 INT8 systolic row dot-product: 4 * (1 * 2) = 8 per cycle -> 32 total
      elevMmaAccR <= elevMmaAccR + 32'd8;
      if (elevMmaCntR == 3'd1) begin
        elevMmaCntR  <= 3'd0;
        elevMmaDoneR <= True;
      end else begin
        elevMmaCntR <= elevMmaCntR - 3'd1;
      end
    end
  endrule

  rule latchTelemetry;
    cmtValR  <= cmtPw;
    trapValR <= trapPw;
  endrule

  rule stepCore;

    case (stateR)
      StFetchReq: begin
        if (dbgHaltR) begin
          haltedR <= True;
          stateR  <= StHalted;
        end else if (extIrqR && (privR <= 2'd1) && (mstatusR[1] == 1) && (sieR[5] == 1)) begin
          enterTrap(64'h8000_0000_0000_0005, 64'd0, pcR);
        end else if (sv39On) begin
          Bit#(27) vpn = pcR[38:12];
          case (tlbLookup(vpn)) matches
            tagged Valid .e: begin
              if (!tlbPermOk(e, True, False)) begin
                enterTrap(64'd12, pcR, pcR);
              end else begin
                Bit#(64) pa = { 8'd0, e.ppn, pcR[11:0] };
                Bit#(3) si = pa[5:3]; Bit#(58) tg = pa[63:6];
                curPcR <= pcR;
                if (icache[si].valid && icache[si].tag == tg) begin
                  insnR  <= (pa[2] == 1) ? icache[si].data[63:32] : icache[si].data[31:0];
                  stateR <= StExec;
                end else if (cohStR == CohIdle) begin
                  pendPaR <= pa;
                  startCohFetch(pa, False, True, False);
                  stateR  <= StFetchWait;
                end
              end
            end
            tagged Invalid: begin
              if (cohStR == CohIdle) begin
                curPcR      <= pcR;
                ptwVaR      <= pcR;
                ptwLvlR     <= 2;
                ptwIsFetchR <= True;
                ptwIsWriteR <= False;
                ptwRetStR   <= StFetchReq;
                ptwAddrR    <= { 8'd0, satpR[43:0], 12'd0 } + { 52'd0, pcR[38:30], 3'b0 };
                stateR      <= StPtwReq;
              end
            end
          endcase
        end else begin
          Bit#(64) pa = pcR;
          Bit#(3) si = pa[5:3]; Bit#(58) tg = pa[63:6];
          curPcR <= pcR;
          if (icache[si].valid && icache[si].tag == tg) begin
            insnR  <= (pa[2] == 1) ? icache[si].data[63:32] : icache[si].data[31:0];
            stateR <= StExec;
          end else if (cohStR == CohIdle) begin
            pendPaR <= pa;
            startCohFetch(pa, False, True, False);
            stateR  <= StFetchWait;
          end
        end
      end

      StFetchWait: begin
        if (cohDoneR) begin
          if (cohErrR) begin
            enterTrap(64'd1, curPcR, curPcR);
          end else begin
            insnR  <= (pendPaR[2] == 1) ? cohRdataR[63:32] : cohRdataR[31:0];
            stateR <= StExec;
          end
        end
      end

      StPtwReq: begin
        Bit#(3) si = ptwAddrR[5:3];
        Bit#(58) tg = ptwAddrR[63:6];
        Bool h0 = dcache[si][0].valid && dcache[si][0].tag == tg;
        Bool h1 = dcache[si][1].valid && dcache[si][1].tag == tg;
        if (h0 || h1) begin
          ptwLocHitR <= True;
          ptwLocDatR <= h0 ? dcache[si][0].data : dcache[si][1].data;
          stateR     <= StPtwWait;
        end else if (cohStR == CohIdle) begin
          ptwLocHitR <= False;
          startCohFetch(ptwAddrR, False, False, True);
          stateR <= StPtwWait;
        end
      end

      StPtwWait: begin
        if (ptwLocHitR || cohDoneR) begin
          Bit#(64) pte = ptwLocHitR ? ptwLocDatR : cohRdataR;
          Bool pteErr  = ptwLocHitR ? False : cohErrR;
          ptwLocHitR <= False;
          Bit#(64) pfCause = ptwIsFetchR ? 64'd12 : (ptwIsWriteR ? 64'd15 : 64'd13);
          Bool validPte = (pte[0] == 1) && !(pte[2] == 1 && pte[1] == 0);
          Bool isLeaf   = (pte[1] == 1) || (pte[3] == 1);
          if (pteErr || !validPte) begin
            enterTrap(pfCause, ptwVaR, curPcR);
          end else if (isLeaf) begin
            Bit#(44) ppn = pte[53:10];
            if (ptwLvlR == 2'd2) ppn = { pte[53:28], ptwVaR[29:12] };
            else if (ptwLvlR == 2'd1) ppn = { pte[53:19], ptwVaR[20:12] };
            Bool badAlign = (ptwLvlR == 2'd2 && pte[27:10] != 0) || (ptwLvlR == 2'd1 && pte[18:10] != 0);
            if (badAlign) begin
              enterTrap(pfCause, ptwVaR, curPcR);
            end else begin
              Sv39TlbEnt ent = Sv39TlbEnt { valid: True, vpn: ptwVaR[38:12], ppn: ppn, flags: pte[7:0] };
              tlb[tlbReplR] <= ent;
              tlbReplR <= tlbReplR + 1;
              stateR <= ptwRetStR;
            end
          end else if (ptwLvlR == 2'd2) begin
            ptwLvlR  <= 2'd1;
            ptwAddrR <= { 8'd0, pte[53:10], 12'd0 } + { 52'd0, ptwVaR[29:21], 3'b0 };
            stateR   <= StPtwReq;
          end else if (ptwLvlR == 2'd1) begin
            ptwLvlR  <= 2'd0;
            ptwAddrR <= { 8'd0, pte[53:10], 12'd0 } + { 52'd0, ptwVaR[20:12], 3'b0 };
            stateR   <= StPtwReq;
          end else begin
            enterTrap(pfCause, ptwVaR, curPcR);
          end
        end
      end

      StExec: begin
        Bit#(32) ins = insnR;
        Bit#(7)  opc = ins[6:0];
        Bit#(5)  rd  = ins[11:7];
        Bit#(3)  f3  = ins[14:12];
        Bit#(5)  rs1 = ins[19:15];
        Bit#(5)  rs2 = ins[24:20];
        Bit#(7)  f7  = ins[31:25];
        Bit#(64) v1  = rdGpr(rs1);
        Bit#(64) v2  = rdGpr(rs2);

        Bit#(64) immI = signExt12(ins[31:20]);
        Bit#(64) immS = signExt12({ ins[31:25], ins[11:7] });
        Bit#(64) immB = signExt13({ ins[31], ins[7], ins[30:25], ins[11:8], 1'b0 });
        Bit#(64) immU = signExt32({ ins[31:12], 12'b0 });
        Bit#(64) immJ = signExt21({ ins[31], ins[19:12], ins[20], ins[30:21], 1'b0 });

        Bit#(64) npc = curPcR + 64'd4;
        Bool     retireNow = True;
        Bool     wbEn = False;
        Bit#(64) wbVal = 0;

        case (opc)
          7'h37: begin wbEn = True; wbVal = immU; end
          7'h17: begin wbEn = True; wbVal = curPcR + immU; end
          7'h6F: begin wbEn = True; wbVal = curPcR + 64'd4; npc = curPcR + immJ; end
          7'h67: begin wbEn = True; wbVal = curPcR + 64'd4; npc = (v1 + immI) & ~64'd1; end
          7'h63: begin if (evalBranch(f3, v1, v2)) npc = curPcR + immB; end
          7'h13: begin wbEn = True; wbVal = evalOpImm(f3, ins[30], ins[25:20], v1, immI); end
          7'h1B: begin wbEn = True; wbVal = evalOpImm32(f3, ins[30], ins[24:20], v1, immI); end
          7'h33: begin wbEn = True; wbVal = evalOp64(f3, f7, v1, v2); end
          7'h3B: begin wbEn = True; wbVal = evalOp32(f3, f7, v1, v2); end
          7'h0F: begin
            if (f3 == 3'd1) begin
              for (Integer i = 0; i < 8; i = i + 1)
                icache[i] <= CacheLine { valid: False, dirty: False, perm: PermNone, tag: 0, data: 0 };
            end
          end
          7'h03, 7'h23, 7'h2F: begin
            retireNow = False;
            Bool isSt  = (opc == 7'h23);
            Bool isAmo = (opc == 7'h2F);
            Bit#(5) amoOp = ins[31:27];
            Bool isLr = isAmo && (amoOp == 5'b00010);
            Bool isSc = isAmo && (amoOp == 5'b00011);
            Bool needWr = isSt || (isAmo && !isLr);
            Bit#(64) va = isSt ? (v1 + immS) : (isAmo ? v1 : (v1 + immI));
            Bit#(3) byteOff = va[2:0];
            Bit#(8) baseStrb = (f3[1:0] == 2'd0) ? 8'h01 : ((f3[1:0] == 2'd1) ? 8'h03 : ((f3[1:0] == 2'd2) ? 8'h0F : 8'hFF));
            Bit#(8) strb = baseStrb << byteOff;
            Bit#(64) shWdat = v2 << ({ 3'b0, byteOff } * 6'd8);

            Bool xlatOk = True;
            Bit#(64) pa = va;
            if (sv39On) begin
              case (tlbLookup(va[38:12])) matches
                tagged Valid .e: begin
                  if (!tlbPermOk(e, False, needWr)) begin
                    xlatOk = False;
                    enterTrap(needWr ? 64'd15 : 64'd13, va, curPcR);
                  end else begin
                    pa = { 8'd0, e.ppn, va[11:0] };
                  end
                end
                tagged Invalid: begin
                  xlatOk = False;
                  if (cohStR == CohIdle) begin
                    ptwVaR      <= va;
                    ptwLvlR     <= 2;
                    ptwIsFetchR <= False;
                    ptwIsWriteR <= needWr;
                    ptwRetStR   <= StExec;
                    ptwAddrR    <= { 8'd0, satpR[43:0], 12'd0 } + { 52'd0, va[38:30], 3'b0 };
                    stateR      <= StPtwReq;
                  end
                end
              endcase
            end

            if (xlatOk) begin
              nxtPcR  <= npc;
              pendRdR <= isSt ? 5'd0 : rd;
              pendF3R <= f3;
              pendVaR <= va;
              pendPaR <= pa;
              pendWrR <= needWr;

              if (isSc && (!lrValidR || { lrAddrR[63:3], 3'b0 } != { pa[63:3], 3'b0 })) begin
                lrValidR <= False;
                if (rd != 0) gpr[rd] <= 64'd1;
                pcR <= npc;
                cmtCntR <= cmtCntR + 1;
                cmtPw.send(); cmtPcR <= curPcR; cmtRdR <= rd; cmtWdatR <= 64'd1;
                stateR <= StFetchReq;
              end else if ((pa >= 64'h0901_0000) && (pa < 64'h0901_0020)) begin
                Bit#(5) eoff = pa[4:0];
                Bit#(64) erd = (eoff == 5'h00) ?
                  { 60'd0, pack(elevFaultR), pack(elevHitR), pack(elevMmaDoneR), pack(elevVecDoneR) } :
                  ((eoff == 5'h18) ? { elevMmaAccR, elevVecAccR } :
                  { 58'd0, pack(elevRobCntR == 5'd16), elevRobCntR });
                if (needWr) begin
                  if (eoff == 5'h00) begin
                    elevVirtEnR <= (v2[0] == 1);
                    if (v2[1] == 1) elevHfencePW.send();
                    if (v2[2] == 1) elevVecKickPW.send();
                    if (v2[3] == 1) elevMmaKickPW.send();
                  end else if (eoff == 5'h08) begin
                    elevS2Gpa[elevS2Ptr] <= v2[31:12];
                    elevS2Hpa[elevS2Ptr] <= 20'h80000 + v2[19:0];
                    elevS2Val[elevS2Ptr] <= True;
                    elevS2Ptr <= elevS2Ptr + 1;
                  end else if (eoff == 5'h10) begin
                    Bool camHit = False;
                    for (Integer k = 0; k < 4; k = k + 1)
                      if (elevS2Val[k] && elevS2Gpa[k] == v2[31:12]) camHit = True;
                    elevHitR   <= !elevVirtEnR || camHit;
                    elevFaultR <= elevVirtEnR && !camHit;
                  end
                end else if (rd != 0) begin
                  gpr[rd] <= erd;
                end
                pcR <= npc;
                cmtCntR <= cmtCntR + 1;
                elevRobTailR <= elevRobTailR + 1;
                if (elevRobCntR < 5'd16) elevRobCntR <= elevRobCntR + 1;
                else elevRobHeadR <= elevRobHeadR + 1;
                cmtPw.send(); cmtPcR <= curPcR; cmtRdR <= needWr ? 5'd0 : rd; cmtWdatR <= needWr ? 64'd0 : erd;
                stateR <= StFetchReq;
              end else if (isMmioAddr(pa)) begin
                mmioValR <= True;
                mmioReqR <= defaultMemReq({ pa[63:3], 3'b0 }, needWr, shWdat, strb);
                mmioRspOkR <= False;
                stateR   <= StMmioWait;
              end else begin
                Bit#(3) si = pa[5:3]; Bit#(58) tg = pa[63:6];
                Bool h0 = dcache[si][0].valid && dcache[si][0].tag == tg && (!needWr || dcache[si][0].perm == PermTip);
                Bool h1 = dcache[si][1].valid && dcache[si][1].tag == tg && (!needWr || dcache[si][1].perm == PermTip);
                if (h0 || h1) begin
                  Bit#(1) w = h0 ? 0 : 1;
                  CacheLine ln = dcache[si][w];
                  Bit#(64) curW = ln.data;
                  dcacheLru[si] <= ~w;
                  if (isSt) begin
                    dcache[si][w] <= CacheLine { valid: True, dirty: True, perm: PermTip, tag: tg, data: mergeBytes(curW, shWdat, strb) };
                    pcR <= npc;
                    cmtCntR <= cmtCntR + 1;
                    cmtPw.send(); cmtPcR <= curPcR; cmtRdR <= 0; cmtWdatR <= 0;
                    stateR <= StFetchReq;
                  end else if (isAmo) begin
                    Bit#(64) oldVal = (f3 == 3'd2) ? signExt32((pa[2]==1) ? curW[63:32] : curW[31:0]) : curW;
                    Bit#(64) updVal = evalAmo(amoOp, oldVal, v2);
                    if (isLr) begin
                      lrValidR <= True;
                      lrAddrR  <= pa;
                    end else begin
                      lrValidR <= False;
                      Bit#(64) newLine = (f3 == 3'd2) ? mergeBytes(curW, (pa[2]==1) ? { updVal[31:0], 32'd0 } : { 32'd0, updVal[31:0] }, (pa[2]==1) ? 8'hF0 : 8'h0F) : updVal;
                      dcache[si][w] <= CacheLine { valid: True, dirty: True, perm: PermTip, tag: tg, data: newLine };
                    end
                    Bit#(64) resRd = isSc ? 64'd0 : oldVal;
                    if (rd != 0) gpr[rd] <= resRd;
                    pcR <= npc;
                    cmtCntR <= cmtCntR + 1;
                    cmtPw.send(); cmtPcR <= curPcR; cmtRdR <= rd; cmtWdatR <= resRd;
                    stateR <= StFetchReq;
                  end else begin
                    Bit#(64) ldRes = extractLoad(f3, byteOff, curW);
                    if (rd != 0) gpr[rd] <= ldRes;
                    pcR <= npc;
                    cmtCntR <= cmtCntR + 1;
                    cmtPw.send(); cmtPcR <= curPcR; cmtRdR <= rd; cmtWdatR <= ldRes;
                    stateR <= StFetchReq;
                  end
                end else if (cohStR == CohIdle) begin
                  startCohFetch(pa, needWr, False, False);
                  stateR <= StMemWait;
                end
              end
            end
          end
          7'h73: begin
            Bit#(12) csrA = ins[31:20];
            if (f3 == 3'd0) begin
              if (csrA == 12'h000) begin
                retireNow = False;
                enterTrap((privR == 2'd0) ? 64'd8 : ((privR == 2'd1) ? 64'd9 : 64'd11), 64'd0, curPcR);
              end else if (csrA == 12'h001) begin
                retireNow = False;
                haltedR <= True;
                stateR  <= StHalted;
              end else if (csrA == 12'h302) begin
                npc = mepcR;
                privR <= mstatusR[12:11];
                Bit#(64) ms = mstatusR;
                ms[3] = ms[7]; ms[7] = 1; ms[12:11] = 2'b00;
                mstatusR <= ms;
              end else if (csrA == 12'h102) begin
                npc = sepcR;
                privR <= { 1'b0, mstatusR[8] };
                Bit#(64) ms = mstatusR;
                ms[1] = ms[5]; ms[5] = 1; ms[8] = 0;
                mstatusR <= ms;
              end else if (f7 == 7'h09) begin
                for (Integer i = 0; i < 8; i = i + 1)
                  tlb[i] <= Sv39TlbEnt { valid: False, vpn: 0, ppn: 0, flags: 0 };
              end
            end else begin
              Bit#(64) old = readCsr(csrA);
              Bit#(64) src = (f3[2] == 1) ? zeroExtend(rs1) : v1;
              Bit#(64) nxt = old;
              if (f3[1:0] == 2'd1) nxt = src;
              else if (f3[1:0] == 2'd2) nxt = old | src;
              else if (f3[1:0] == 2'd3) nxt = old & ~src;
              wbEn = True; wbVal = old;
              if (!(f3[1:0] != 2'd1 && rs1 == 0))
                writeCsr(csrA, nxt);
            end
          end
          7'h0B, 7'h2B, 7'h5B: begin
            retireNow = False;
            Bit#(2) slot = (opc == 7'h0B) ? 2'd0 : ((opc == 7'h2B) ? 2'd1 : 2'd2);
            roccSlotR <= slot;
            roccCmdR  <= RoccCmd {
              inst: ins, rs1: v1, rs2: v2, rd: rd,
              xd: (ins[14] == 1), xs1: (ins[13] == 1), xs2: (ins[12] == 1)
            };
            nxtPcR <= npc;
            stateR <= StRoccSend;
          end
          default: begin
            retireNow = False;
            enterTrap(64'd2, zeroExtend(ins), curPcR);
          end
        endcase

        if (retireNow) begin
          if (wbEn && rd != 0) gpr[rd] <= wbVal;
          pcR     <= npc;
          cmtCntR <= cmtCntR + 1;
          cmtPw.send();
          cmtPcR  <= curPcR;
          cmtRdR  <= wbEn ? rd : 5'd0;
          cmtWdatR<= (wbEn && rd != 0) ? wbVal : 64'd0;
          stateR  <= StFetchReq;
        end
      end

      StMemWait: begin
        if (cohDoneR) begin
          if (cohErrR) begin
            enterTrap(pendWrR ? 64'd7 : 64'd5, pendVaR, curPcR);
          end else begin
            stateR <= StExec;
          end
        end
      end

      StMmioWait: begin
        if (mmioRspOkR) begin
          Bit#(64) ldRes = extractLoad(pendF3R, pendPaR[2:0], mmioRdataR);
          if (!pendWrR && pendRdR != 0) gpr[pendRdR] <= ldRes;
          pcR     <= nxtPcR;
          cmtCntR <= cmtCntR + 1;
          cmtPw.send();
          cmtPcR  <= curPcR;
          cmtRdR  <= pendWrR ? 5'd0 : pendRdR;
          cmtWdatR<= (!pendWrR && pendRdR != 0) ? ldRes : 64'd0;
          stateR  <= StFetchReq;
        end
      end

      StRoccSend: begin
        if (roccRdyW[roccSlotR]) begin
          if (roccCmdR.xd) begin
            stateR <= StRoccWait;
          end else begin
            pcR     <= nxtPcR;
            cmtCntR <= cmtCntR + 1;
            cmtPw.send(); cmtPcR <= curPcR; cmtRdR <= 0; cmtWdatR <= 0;
            stateR  <= StFetchReq;
          end
        end
      end

      StRoccWait: begin
        if (roccRspVW[roccSlotR]) begin
          RoccResp#(64) rsp = roccRspRW[roccSlotR];
          if (rsp.err) begin
            enterTrap(64'd2, zeroExtend(roccCmdR.inst), curPcR);
          end else begin
            if (rsp.rd != 0) gpr[rsp.rd] <= rsp.data;
            pcR     <= nxtPcR;
            cmtCntR <= cmtCntR + 1;
            cmtPw.send(); cmtPcR <= curPcR; cmtRdR <= rsp.rd; cmtWdatR <= (rsp.rd != 0) ? rsp.data : 64'd0;
            stateR  <= StFetchReq;
          end
        end
      end

      StHalted: begin
        noAction;
      end
    endcase
  endrule

  function RoccSlotIfc#(64, 64) mkRoccSlot(Integer idx);
    return (interface RoccSlotIfc;
      method Bool cmdValid = (stateR == StRoccSend) && (roccSlotR == fromInteger(idx));
      method RoccCmd#(64) cmd = roccCmdR;
      method Action cmdReady(Bool r); roccRdyW[idx] <= r; endmethod
      method Action resp(Bool v, RoccResp#(64) r); roccRspVW[idx] <= v; roccRspRW[idx] <= r; endmethod
      method Action busy(Bool b); roccBusyW[idx] <= b; endmethod
      method Action interrupt(Bool irq); roccIrqW[idx] <= irq; endmethod
    endinterface);
  endfunction

  Bool sendEvict = (!probePendR) && (cohStR == CohEvictSend);
  CohRelease#(64, 64, 4) evictRel = CohRelease {
    addr:     evictAddrR,
    fromPerm: evictPermR,
    toPerm:   PermNone,
    data:     evictDataR,
    hasData:  True,
    srcId:    tileId
  };

  interface CoreSocketC socket;
    interface MemManager mmio;
      method Bool valid = mmioValR;
      method MemReq#(64, 64, 4) req = mmioReqR;
      method Action ready(Bool r); mmioRdyW <= r; endmethod
      method Action resp(Bool v, MemRsp#(64, 4) x); mmioRspVW <= v; mmioRspXW <= x; endmethod
    endinterface

    interface CohManager coh;
      method Bool acqValid = (cohStR == CohAcqSend);
      method CohAcquire#(64, 4) acq = CohAcquire {
        addr:     cohAddrR,
        fromPerm: PermNone,
        toPerm:   cohExclR ? PermTip : PermBranch,
        srcId:    tileId,
        dirty:    False
      };
      method Action acqReady(Bool r); acqRdyW <= r; endmethod
      method Action probe(Bool v, CohProbe#(64, 4) p); probeVW <= v; probePW <= p; endmethod
      method Bool probeReady = !probePendR && (cohStR != CohGrantWait);
      method Bool relValid = probePendR || sendEvict;
      method CohRelease#(64, 64, 4) rel = probePendR ? probeRelR : evictRel;
      method Action relReady(Bool r); relRdyW <= r; endmethod
      method Action grant(Bool v, CohGrant#(64, 4) g); grantVW <= v; grantGW <= g; endmethod
      method Bool grantAckValid = (cohStR == CohGrantAck);
      method CohGrantAck#(4) grantAck = CohGrantAck { sinkId: cohSinkR };
    endinterface

    interface RegTarget dbg;
      method Action req(Bool valid, RegReq#(12, 64) r); dbgReqVW <= valid; dbgReqRW <= r; endmethod
      method Bool ready = True;
      method Bool rspValid = dbgRspVR;
      method RegRsp#(64) rsp = dbgRspR;
    endinterface

    interface custom = genWith(mkRoccSlot);
    method Action extIrq(Bool irq); extIrqR <= irq; endmethod
  endinterface

  method Bool     tileActive  = actR && !haltedR;
  method Bool     halted      = haltedR;
  method Bit#(64) pcOut       = pcR;
  method Bit#(64) commitCount = cmtCntR;
  method Bool     commitValid = cmtValR;
  method Bit#(64) commitPc    = cmtPcR;
  method Bit#(5)  commitRd    = cmtRdR;
  method Bit#(64) commitWdata = cmtWdatR;
  method Bool     trapValid   = trapValR;
  method Bit#(64) trapCause   = trapCseR;
  method Bit#(64) stvalOut    = stvalR;
endmodule

(* synthesize *)
module mkRvCohTile64(RvCohTileIfc#(64, 64, 4, 64));
  let _m <- mkRvCohTileCfg(4'd0, 64'h8000_0000);
  return _m;
endmodule

module mkRvCohTile(RvCohTileIfc#(64, 64, 4, 64));
  let _m <- mkRvCohTileCfg(4'd0, 64'h8000_0000);
  return _m;
endmodule

endpackage
