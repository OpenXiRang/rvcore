package rvcore.soc

import spinal.core._
import rvcore.cfg.RvConfig
import rvcore.pipe.FrontendBpu
import rvcore.ext.{AluBitmanipMulDiv, AtomicCryptoCfi}
import rvcore.mmu.PrivMmuPmp
import rvcore.ras.RasSecdedWatchdog

/// Top-level SpinalHDL 1.15.1 superset core combining BPU, Zkt ALU/Div, CFI, MMU/Sspmp, ECC, and RoCC.
class RvSupersetCore(val cfg: RvConfig = RvConfig.rva23s64) extends Component {
  val io = new Bundle {
    // Execution
    val exStart       = in Bool()
    val exOp          = in UInt(5 bits)
    val exA           = in UInt(cfg.xlen bits)
    val exB           = in UInt(cfg.xlen bits)
    val zktMode       = in Bool()
    val exBusy        = out Bool()
    val exDone        = out Bool()
    val exResult      = out UInt(cfg.xlen bits)
    // Branch predictor
    val fetchPc       = in UInt(cfg.xlen bits)
    val predTaken     = out Bool()
    val predTgt       = out UInt(cfg.xlen bits)
    val updValid      = in Bool()
    val updPc         = in UInt(cfg.xlen bits)
    val updTaken      = in Bool()
    val updTgt        = in UInt(cfg.xlen bits)
    // Hardware CFI & pointer masking & RoCC
    val cfiCheckValid = in Bool()
    val isSsPopChk    = in Bool()
    val isIndCall     = in Bool()
    val isLpad        = in Bool()
    val raExpected    = in UInt(cfg.xlen bits)
    val raShadowTop   = in UInt(cfg.xlen bits)
    val cfiTrap       = out Bool()
    val cfiCause      = out UInt(6 bits)
    val elpState      = out Bool()
    val ptrMasked     = out UInt(cfg.xlen bits)
    val custValid     = in Bool()
    val custOpcode    = in UInt(7 bits)
    val roccHit       = out Bits(3 bits)
    // RAS ECC & watchdog
    val errInject     = in Bits(39 bits)
    val eccDecWord    = out Bits(32 bits)
    val eccCe         = out Bool()
    val eccUe         = out Bool()
    val eccFaultCnt   = out UInt(16 bits)
    val busPending    = in Bool()
    val busRsp        = in Bool()
    val busTimeout    = out Bool()
    // Telemetry & QoS
    val qosOut        = out UInt(4 bits)
    val sPmpFault     = out Bool()
    val minstret      = out UInt(64 bits)
    val mcycle        = out UInt(64 bits)
    val traceHead     = out UInt(4 bits)
    val traceLastPc   = out UInt(cfg.xlen bits)
  }

  val bpu = new FrontendBpu(cfg)
  bpu.io.fetchPc  := io.fetchPc
  bpu.io.updValid := io.updValid
  bpu.io.updPc    := io.updPc
  bpu.io.updTaken := io.updTaken
  bpu.io.updTgt   := io.updTgt
  bpu.io.rasPush  := io.isIndCall
  bpu.io.rasPop   := io.isSsPopChk
  bpu.io.rasAddr  := io.raExpected
  io.predTaken    := bpu.io.predTaken
  io.predTgt      := bpu.io.predTgt

  val alu = new AluBitmanipMulDiv(cfg)
  alu.io.start   := io.exStart
  alu.io.op      := io.exOp
  alu.io.a       := io.exA
  alu.io.b       := io.exB
  alu.io.zktMode := io.zktMode
  io.exBusy      := alu.io.busy
  io.exDone      := alu.io.done
  io.exResult    := alu.io.result

  val cfi = new AtomicCryptoCfi(cfg)
  cfi.io.cfiCheckValid := io.cfiCheckValid
  cfi.io.isSsPopChk    := io.isSsPopChk
  cfi.io.isIndCall     := io.isIndCall
  cfi.io.isLpad        := io.isLpad
  cfi.io.raExpected    := io.raExpected
  cfi.io.raShadowTop   := io.raShadowTop
  cfi.io.ptrIn         := io.exA
  cfi.io.ptrMaskBits   := U(8, 6 bits)
  cfi.io.custValid     := io.custValid
  cfi.io.custOpcode    := io.custOpcode
  io.cfiTrap           := cfi.io.cfiTrap
  io.cfiCause          := cfi.io.cfiCause
  io.elpState          := cfi.io.elpState
  io.ptrMasked         := cfi.io.ptrMasked
  io.roccHit           := cfi.io.roccHit

  val ras = new RasSecdedWatchdog(cfg)
  ras.io.encData    := io.exA(31 downto 0).asBits
  ras.io.errInject  := io.errInject
  ras.io.busPending := io.busPending
  ras.io.busRsp     := io.busRsp
  io.eccDecWord     := ras.io.decWord
  io.eccCe          := ras.io.eccCe
  io.eccUe          := ras.io.eccUe
  io.eccFaultCnt    := ras.io.faultCnt
  io.busTimeout     := ras.io.busTimeout

  val mmu = new PrivMmuPmp(cfg)
  mmu.io.retireValid := io.exDone
  mmu.io.retirePc    := io.fetchPc
  mmu.io.isBranch    := io.updValid
  mmu.io.qosSet      := io.custValid
  mmu.io.qosVal      := io.exB(3 downto 0)
  mmu.io.privMode    := U(1, 2 bits)
  mmu.io.sPmpAllow   := True
  mmu.io.reqIsExec   := False
  io.qosOut          := mmu.io.qosOut
  io.sPmpFault       := mmu.io.sPmpFault
  io.minstret        := mmu.io.minstret
  io.mcycle          := mmu.io.mcycle
  io.traceHead       := mmu.io.traceHead
  io.traceLastPc     := mmu.io.traceLastPc
}

object GenRvSuperset extends App {
  val outDir = if (args.nonEmpty) args(0) else "../rtl"
  SpinalConfig(
    mode = SystemVerilog,
    targetDirectory = outDir,
    defaultConfigForClockDomains = ClockDomainConfig(resetKind = SYNC, resetActiveLevel = LOW)
  ).generate(new RvSupersetCore(RvConfig.rva23s64))
  val svPath = java.nio.file.Paths.get(outDir, "RvSupersetCore.sv")
  val lines = java.nio.file.Files.readAllLines(svPath)
  val sb = new StringBuilder
  sb.append("/* verilator lint_off DECLFILENAME */\n")
  val it = lines.iterator()
  while (it.hasNext) {
    val l = it.next()
    if (l.contains("wire") && l.contains("_zz_")) {
      sb.append("/* verilator lint_off UNUSEDSIGNAL */\n")
      sb.append(l).append("\n")
      sb.append("/* verilator lint_on UNUSEDSIGNAL */\n")
    } else {
      sb.append(l).append("\n")
    }
  }
  sb.append("/* verilator lint_on DECLFILENAME */\n")
  java.nio.file.Files.writeString(svPath, sb.toString)
}
