package rvcore.pipe

import spinal.core._
import rvcore.cfg.RvConfig

/// Compact bimodal/tagged BPU with uBTB and hardware RAS for 1/2-wide fetch.
class FrontendBpu(cfg: RvConfig) extends Component {
  val io = new Bundle {
    val fetchPc   = in UInt(cfg.xlen bits)
    val predTaken = out Bool()
    val predTgt   = out UInt(cfg.xlen bits)
    val updValid  = in Bool()
    val updPc     = in UInt(cfg.xlen bits)
    val updTaken  = in Bool()
    val updTgt    = in UInt(cfg.xlen bits)
    val rasPush   = in Bool()
    val rasPop    = in Bool()
    val rasAddr   = in UInt(cfg.xlen bits)
  }

  val entries = 16
  val bht = Vec(Reg(UInt(2 bits)) init(1), entries)
  val btbTag = Vec(Reg(UInt(16 bits)) init(0), entries)
  val btbTgt = Vec(Reg(UInt(cfg.xlen bits)) init(0), entries)
  val ghr = Reg(UInt(4 bits)) init(0)

  val rasDepth = 8
  val ras = Vec(Reg(UInt(cfg.xlen bits)) init(0), rasDepth)
  val rasPtr = Reg(UInt(3 bits)) init(0)

  def foldTag(pc: UInt): UInt = {
    if (cfg.xlen == 64) {
      val hi = pc(63 downto 54) ## pc(1 downto 0)
      pc(21 downto 6) ^ pc(37 downto 22) ^ pc(53 downto 38) ^ hi.asUInt.resize(16)
    } else {
      pc(21 downto 6) ^ (pc(31 downto 22) ## pc(1 downto 0)).asUInt.resize(16)
    }
  }

  val fIdx = (io.fetchPc(5 downto 2) ^ ghr)
  val fTag = foldTag(io.fetchPc)
  val hit = btbTag(fIdx) === fTag
  val bhtEntry = bht(fIdx)
  val takenPred = bhtEntry >= 2
  io.predTaken := hit && takenPred
  io.predTgt := io.rasPop ? ras(rasPtr - 1) | (hit ? btbTgt(fIdx) | (io.fetchPc + 4))

  val uIdx = (io.updPc(5 downto 2) ^ ghr)
  val uTag = foldTag(io.updPc)
  when(io.updValid) {
    ghr := (ghr(2 downto 0) ## io.updTaken).asUInt
    btbTag(uIdx) := uTag
    btbTgt(uIdx) := io.updTgt
    when(io.updTaken && bht(uIdx) =/= 3) { bht(uIdx) := bht(uIdx) + 1 }
    when(!io.updTaken && bht(uIdx) =/= 0) { bht(uIdx) := bht(uIdx) - 1 }
  }

  when(io.rasPush) {
    ras(rasPtr) := io.rasAddr
    rasPtr := rasPtr + 1
  } elsewhen(io.rasPop) {
    rasPtr := rasPtr - 1
  }
}
