package rvcore.soc

import spinal.core._
import rvcore.cfg.RvConfig
import rvcore.ooo.RvOoOEngine
import rvcore.vec.RvVecMatUnit
import rvcore.hyp.RvHypMmu

class RvElevateWrap(val cfg: RvConfig = RvConfig.rvb231s64) extends Component {
  val ooo = new RvOoOEngine(cfg)
  val vec = new RvVecMatUnit(cfg)
  val hyp = new RvHypMmu(cfg)
  val io = new Bundle {
    val dispValid  = in  Vec(Bool(), cfg.issueWidth)
    val dispIsBr   = in  Vec(Bool(), cfg.issueWidth)
    val wbValid    = in  Bool()
    val brMispred  = in  Bool()
    val robFull    = out Bool()
    val robCount   = out UInt((log2Up(cfg.oooRobEntries) + 1) bits)
    val vecValid   = in  Bool()
    val vecOp      = in  UInt(3 bits)
    val vecDone    = out Bool()
    val mmaStart   = in  Bool()
    val mmaDone    = out Bool()
    val virtEn     = in  Bool()
    val hfence     = in  Bool()
    val reqValid   = in  Bool()
    val reqGpa     = in  UInt(32 bits)
    val s2WrValid  = in  Bool()
    val s2WrGpa    = in  UInt(32 bits)
    val s2WrHpa    = in  UInt(32 bits)
    val s2WrPerm   = in  Bool()
    val guestFault = out Bool()
    val respHit    = out Bool()
  }
  ooo.io.dispValid := io.dispValid
  ooo.io.dispArchRd.foreach(_ := U(1, 5 bits))
  ooo.io.dispPhysRd.foreach(_ := U(32, 6 bits))
  ooo.io.dispIsBr := io.dispIsBr
  ooo.io.wbValid := io.wbValid
  ooo.io.wbRobIdx := U(0, log2Up(cfg.oooRobEntries) bits)
  ooo.io.wbPhysRd := U(32, 6 bits)
  ooo.io.brMispred := io.brMispred
  ooo.io.brCkptId := U(0, 2 bits)
  io.robFull := ooo.io.robFull
  io.robCount := ooo.io.robCount

  vec.io.vecValid := io.vecValid
  vec.io.vecOp := io.vecOp
  vec.io.vecA.foreach(_ := U(3, 32 bits))
  vec.io.vecB.foreach(_ := U(5, 32 bits))
  vec.io.vecC.foreach(_ := U(7, 32 bits))
  io.vecDone := vec.io.vecDone
  vec.io.mmaStart := io.mmaStart
  vec.io.mmaA.foreach(_ := S(1, 8 bits))
  vec.io.mmaB.foreach(_ := S(2, 8 bits))
  vec.io.mmaAccIn.foreach(_ := S(0, 32 bits))
  io.mmaDone := vec.io.mmaDone

  hyp.io.virtEn := io.virtEn
  hyp.io.hgatp := U(0, 64 bits)
  hyp.io.vsatp := U(0, 64 bits)
  hyp.io.hfence := io.hfence
  hyp.io.reqValid := io.reqValid
  hyp.io.reqGpa := io.reqGpa
  hyp.io.s2WrValid := io.s2WrValid
  hyp.io.s2WrIdx := U(0, 2 bits)
  hyp.io.s2WrGpa := io.s2WrGpa
  hyp.io.s2WrHpa := io.s2WrHpa
  hyp.io.s2WrPerm := io.s2WrPerm
  io.guestFault := hyp.io.guestFault
  io.respHit := hyp.io.respHit
}

object GenRvElevate extends App {
  val outDir = if (args.nonEmpty) args(0) else "../rtl"
  java.nio.file.Files.createDirectories(java.nio.file.Paths.get(outDir))
  SpinalConfig(
    mode = SystemVerilog,
    targetDirectory = outDir,
    defaultConfigForClockDomains = ClockDomainConfig(resetKind = SYNC, resetActiveLevel = LOW)
  ).generate(new RvElevateWrap(RvConfig.rvb231s64))
}
