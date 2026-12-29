package rvcore.ooo

import spinal.core._
import rvcore.cfg.RvConfig

/// Parameterized wide superscalar Rename + Checkpoint RAT + circular ROB + PRF scoreboard (SpinalHDL).
class RvOoOEngine(val cfg: RvConfig = RvConfig.rva23s64) extends Component {
  val iw   = cfg.issueWidth
  val robN = cfg.oooRobEntries
  val robW = log2Up(robN)
  val pN   = 64
  val pW   = log2Up(pN)
  val cN   = 4
  val cW   = log2Up(cN)

  val io = new Bundle {
    val dispValid   = in  Vec(Bool(), iw)
    val dispArchRd  = in  Vec(UInt(5 bits), iw)
    val dispPhysRd  = in  Vec(UInt(pW bits), iw)
    val dispIsBr    = in  Vec(Bool(), iw)
    val wbValid     = in  Bool()
    val wbRobIdx    = in  UInt(robW bits)
    val wbPhysRd    = in  UInt(pW bits)
    val brMispred   = in  Bool()
    val brCkptId    = in  UInt(cW bits)
    val robFull     = out Bool()
    val robCount    = out UInt((robW + 1) bits)
    val robHead     = out UInt(robW bits)
    val robTail     = out UInt(robW bits)
    val commitValid = out Vec(Bool(), iw)
    val ckptValid   = out Bits(cN bits)
    val prfRdyOut   = out Bits(pN bits)
  }

  val robValid = Vec(RegInit(False), robN)
  val robDone  = Vec(RegInit(False), robN)
  val robHeadR = RegInit(U(0, robW bits))
  val robTailR = RegInit(U(0, robW bits))
  val robCntR  = RegInit(U(0, (robW + 1) bits))
  val prfRdyR  = RegInit(B((BigInt(1) << pN) - 1, pN bits))
  val ckptTail = Vec(RegInit(U(0, robW bits)), cN)
  val ckptCnt  = Vec(RegInit(U(0, (robW + 1) bits)), cN)
  val ckptVldR = RegInit(B(0, cN bits))
  val ckptPtr  = RegInit(U(0, cW bits))

  val full = robCntR > U(robN - iw, (robW + 1) bits)
  io.robFull := full

  val cmtVec = Vec(Bool(), iw)
  var chain: Bool = True
  for (i <- 0 until iw) {
    val idx = (robHeadR + U(i, robW bits)).resized
    val ok  = chain && (U(i, (robW + 1) bits) < robCntR) && robValid(idx) && robDone(idx) && !io.brMispred
    cmtVec(i) := ok
    chain = ok
  }
  io.commitValid := cmtVec
  val cmtN = cmtVec.map(_.asUInt.resize(robW + 1)).reduce(_ + _)

  val nextPrf = Bits(pN bits)
  nextPrf := prfRdyR
  when(io.wbValid) {
    robDone(io.wbRobIdx) := True
    nextPrf := prfRdyR | (B(1, pN bits) |<< io.wbPhysRd)
  }

  when(io.brMispred) {
    val recTail = ckptTail(io.brCkptId)
    val recCnt  = ckptCnt(io.brCkptId)
    robTailR := recTail
    robCntR  := recCnt
    for (i <- 0 until robN) {
      val age = (U(i, robW bits) - robHeadR).resize(robW + 1)
      when(age >= recCnt) {
        robValid(i) := False
        robDone(i)  := False
      }
    }
    ckptVldR := B(0, cN bits)
    prfRdyR  := B((BigInt(1) << pN) - 1, pN bits)
  } otherwise {
    for (i <- 0 until iw) {
      val idx = (robHeadR + U(i, robW bits)).resized
      when(cmtVec(i)) {
        robValid(idx) := False
        robDone(idx)  := False
      }
    }
    robHeadR := (robHeadR + cmtN.resize(robW))

    val reqN = Mux(full, U(0, (robW + 1) bits), io.dispValid.map(_.asUInt.resize(robW + 1)).reduce(_ + _))
    var dOff = U(0, (robW + 1) bits)
    var pMask: Bits = nextPrf
    for (i <- 0 until iw) {
      when(!full && io.dispValid(i)) {
        val slot = (robTailR + dOff.resize(robW))
        robValid(slot) := True
        robDone(slot)  := False
        when(io.dispPhysRd(i) =/= 0) {
          pMask = pMask & ~(B(1, pN bits) |<< io.dispPhysRd(i))
        }
        when(io.dispIsBr(i)) {
          ckptTail(ckptPtr) := slot + 1
          ckptCnt(ckptPtr)  := (robCntR - cmtN + dOff + 1).resize(robW + 1)
          ckptVldR          := ckptVldR | (B(1, cN bits) |<< ckptPtr)
          ckptPtr           := ckptPtr + 1
        }
      }
      dOff = dOff + (!full && io.dispValid(i)).asUInt.resize(robW + 1)
    }
    robTailR := (robTailR + reqN.resize(robW))
    val nextCnt = robCntR - cmtN + reqN
    robCntR := Mux(nextCnt > U(robN, (robW + 1) bits), U(robN, (robW + 1) bits), nextCnt)
    prfRdyR := pMask
  }

  io.robCount  := robCntR
  io.robHead   := robHeadR
  io.robTail   := robTailR
  io.ckptValid := ckptVldR
  io.prfRdyOut := prfRdyR
}
