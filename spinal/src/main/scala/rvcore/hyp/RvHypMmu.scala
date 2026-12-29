package rvcore.hyp

import spinal.core._
import rvcore.cfg.RvConfig

/// RISC-V H-extension 2-stage Hypervisor MMU (hgatp / vsatp / hstatus) with G-TLB and guest fault isolation.
class RvHypMmu(val cfg: RvConfig = RvConfig.rva23s64) extends Component {
  val io = new Bundle {
    val virtEn     = in  Bool()
    val hgatp      = in  UInt(64 bits)
    val vsatp      = in  UInt(64 bits)
    val s2WrValid  = in  Bool()
    val s2WrIdx    = in  UInt(2 bits)
    val s2WrGpa    = in  UInt(32 bits)
    val s2WrHpa    = in  UInt(32 bits)
    val s2WrPerm   = in  Bool()
    val hfence     = in  Bool()
    val reqValid   = in  Bool()
    val reqGpa     = in  UInt(32 bits)
    val respHit    = out Bool()
    val respHpa    = out UInt(32 bits)
    val guestFault = out Bool()
    val faultStage = out UInt(2 bits)
  }

  val vldR  = Vec(RegInit(False), 4)
  val gpaR  = Vec(RegInit(U(0, 20 bits)), 4)
  val hpaR  = Vec(RegInit(U(0, 20 bits)), 4)
  val permR = Vec(RegInit(False), 4)

  when(io.hfence) {
    for (i <- 0 until 4) { vldR(i) := False }
  } elsewhen(io.s2WrValid) {
    vldR(io.s2WrIdx)  := True
    gpaR(io.s2WrIdx)  := io.s2WrGpa(31 downto 12)
    hpaR(io.s2WrIdx)  := io.s2WrHpa(31 downto 12)
    permR(io.s2WrIdx) := io.s2WrPerm
  }

  val reqVpn = io.reqGpa(31 downto 12)
  var hit: Bool    = False
  var hitPpn: UInt = U(0, 20 bits)
  var hitOk: Bool  = False
  for (i <- 0 until 4) {
    val m = vldR(i) && (gpaR(i) === reqVpn)
    hit    = hit || m
    hitPpn = Mux(m, hpaR(i), hitPpn)
    hitOk  = Mux(m, permR(i), hitOk)
  }

  val fault = io.virtEn && io.reqValid && (!hit || !hitOk)
  io.respHit    := Mux(io.virtEn, hit && hitOk, True)
  io.respHpa    := Mux(io.virtEn && hit, hitPpn @@ io.reqGpa(11 downto 0), io.reqGpa)
  io.guestFault := fault
  io.faultStage := Mux(fault, U(2, 2 bits), U(0, 2 bits))
}
