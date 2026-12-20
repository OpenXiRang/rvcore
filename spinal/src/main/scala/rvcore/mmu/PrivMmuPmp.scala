package rvcore.mmu

import spinal.core._
import rvcore.cfg.RvConfig

/// Privileged CSR/MMU/Sspmp/Ziccid/Ssqosid/Smctr trace ring and HPM counter unit.
class PrivMmuPmp(cfg: RvConfig) extends Component {
  val io = new Bundle {
    val retireValid = in Bool()
    val retirePc    = in UInt(cfg.xlen bits)
    val isBranch    = in Bool()
    val qosSet      = in Bool()
    val qosVal      = in UInt(4 bits)
    val qosOut      = out UInt(4 bits)
    val privMode    = in UInt(2 bits) // 0=U, 1=S, 3=M
    val sPmpAllow   = in Bool()
    val reqIsExec   = in Bool()
    val sPmpFault   = out Bool()
    val minstret    = out UInt(64 bits)
    val mcycle      = out UInt(64 bits)
    val traceHead   = out UInt(4 bits)
    val traceLastPc = out UInt(cfg.xlen bits)
  }

  val qosR = Reg(UInt(4 bits)) init(0)
  when(io.qosSet) { qosR := io.qosVal }
  io.qosOut := (if (cfg.extSsqosid) qosR else U(0, 4 bits))

  // Sspmp (2026.08) supervisor MPU enforcement
  io.sPmpFault := Bool(cfg.extSspmp) && (io.privMode === 1) && io.reqIsExec && !io.sPmpAllow

  val cycR = Reg(UInt(64 bits)) init(0)
  val insR = Reg(UInt(64 bits)) init(0)
  cycR := cycR + 1
  when(io.retireValid) { insR := insR + 1 }
  io.mcycle   := cycR
  io.minstret := insR

  // Smctr/Ssctr 16-entry circular branch trace ring
  val trBuf = Vec(Reg(UInt(cfg.xlen bits)) init(0), 16)
  val trPtr = Reg(UInt(4 bits)) init(0)
  when(io.retireValid && io.isBranch) {
    trBuf(trPtr) := io.retirePc
    trPtr := trPtr + 1
  }
  io.traceHead   := trPtr
  io.traceLastPc := trBuf(trPtr - 1)
}
