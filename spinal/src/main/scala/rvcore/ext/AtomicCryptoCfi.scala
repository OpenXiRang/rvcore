package rvcore.ext

import spinal.core._
import rvcore.cfg.RvConfig

/// Hardware CFI (Zicfiss shadow stack + Zicfilp ELP), Supm pointer masking, and 3-slot RoCC dispatch.
class AtomicCryptoCfi(cfg: RvConfig) extends Component {
  val io = new Bundle {
    val cfiCheckValid = in Bool()
    val isSsPopChk    = in Bool()
    val isIndCall     = in Bool()
    val isLpad        = in Bool()
    val raExpected    = in UInt(cfg.xlen bits)
    val raShadowTop   = in UInt(cfg.xlen bits)
    val ptrIn         = in UInt(cfg.xlen bits)
    val ptrMaskBits   = in UInt(6 bits)
    val cfiTrap       = out Bool()
    val cfiCause      = out UInt(6 bits)
    val elpState      = out Bool()
    val ptrMasked     = out UInt(cfg.xlen bits)
    // 3-slot RoCC / Custom opcode routing (custom-0..2)
    val custValid     = in Bool()
    val custOpcode    = in UInt(7 bits)
    val roccHit       = out Bits(3 bits)
  }

  val elpR = RegInit(False)
  val ssMismatch = Bool(cfg.extZicfiss) && io.cfiCheckValid && io.isSsPopChk && (io.raExpected =/= io.raShadowTop)
  val lpMismatch = Bool(cfg.extZicfilp) && io.cfiCheckValid && elpR && !io.isLpad

  when(io.cfiCheckValid) {
    when(io.isIndCall && Bool(cfg.extZicfilp)) {
      elpR := True
    } elsewhen(io.isLpad || lpMismatch) {
      elpR := False
    }
  }

  io.cfiTrap  := ssMismatch || lpMismatch
  io.cfiCause := (ssMismatch || lpMismatch) ? U(18, 6 bits) | U(0, 6 bits)
  io.elpState := elpR

  // Supm/Ssnpm/Smnpm pointer masking (strip top N tag bits)
  val shiftAmt = io.ptrMaskBits
  val masked = (io.ptrIn |<< shiftAmt) |>> shiftAmt
  io.ptrMasked := (if (cfg.extSupm) masked.resize(cfg.xlen) else io.ptrIn)

  io.roccHit(0) := io.custValid && (io.custOpcode === 0x0B) // custom-0 (NPU systolic)
  io.roccHit(1) := io.custValid && (io.custOpcode === 0x2B) // custom-1 (RVV vector)
  io.roccHit(2) := io.custValid && (io.custOpcode === 0x5B) // custom-2 (User custom)
}
