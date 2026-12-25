package rvcore.ras

import spinal.core._
import rvcore.cfg.RvConfig

/// Hsiao SECDED (39,32) encoder/decoder plus bounded bus-hang timeout watchdog.
class RasSecdedWatchdog(cfg: RvConfig) extends Component {
  val io = new Bundle {
    val encData    = in Bits(32 bits)
    val errInject  = in Bits(39 bits)
    val decWord    = out Bits(32 bits)
    val eccCe      = out Bool()
    val eccUe      = out Bool()
    val busPending = in Bool()
    val busRsp     = in Bool()
    val busTimeout = out Bool()
    val faultCnt   = out UInt(16 bits)
  }

  val hCols = Seq(
    0x07, 0x0B, 0x0D, 0x0E, 0x13, 0x15, 0x16, 0x19,
    0x1A, 0x1C, 0x23, 0x25, 0x26, 0x29, 0x2A, 0x2C,
    0x31, 0x32, 0x34, 0x38, 0x43, 0x45, 0x46, 0x49,
    0x4A, 0x4C, 0x51, 0x52, 0x54, 0x58, 0x61, 0x62
  )

  def calcP(d: Bits): Bits = {
    val out = Bits(7 bits)
    for (row <- 0 until 7) {
      var p = False
      for (col <- 0 until 32) {
        if (((hCols(col) >> row) & 1) == 1) p = p ^ d(col)
      }
      out(row) := p
    }
    out
  }

  val encoded = (calcP(io.encData) ## io.encData) ^ io.errInject
  val rawD = encoded(31 downto 0)
  val rawP = encoded(38 downto 32)
  val syn = rawP ^ calcP(rawD)
  val nz = syn =/= 0
  val oddP = syn.xorR
  val ce = nz && oddP
  val ue = nz && !oddP

  val fixMask = Bits(32 bits)
  for (col <- 0 until 32) {
    fixMask(col) := ce && (syn === B(hCols(col), 7 bits))
  }

  io.decWord := rawD ^ fixMask
  io.eccCe := ce
  io.eccUe := ue

  val wdCnt = Reg(UInt(16 bits)) init(0)
  val wdErr = RegInit(False)
  val fCnt  = Reg(UInt(16 bits)) init(0)

  when(io.busPending && !io.busRsp) {
    when(wdCnt >= cfg.busTimeoutCycles) {
      wdErr := True
      wdCnt := 0
      fCnt  := fCnt + 1
    } otherwise {
      wdCnt := wdCnt + 1
    }
  } otherwise {
    wdCnt := 0
    when(io.busRsp) { wdErr := False }
  }
  when(ce || ue) { fCnt := fCnt + 1 }

  io.busTimeout := wdErr
  io.faultCnt   := fCnt
}
