package rvcore.ext

import spinal.core._
import rvcore.cfg.RvConfig

/// Parameterized ALU + Bitmanip + Zicond + Mul/Div with Zkt constant-time lock.
class AluBitmanipMulDiv(cfg: RvConfig) extends Component {
  val io = new Bundle {
    val start   = in Bool()
    val op      = in UInt(5 bits) // 0=add,1=sub,2=and,3=or,4=xor,5=sh1add,6=czero.eqz,7=czero.nez,8=mul,9=divu,10=clmul
    val a       = in UInt(cfg.xlen bits)
    val b       = in UInt(cfg.xlen bits)
    val zktMode = in Bool()
    val busy    = out Bool()
    val done    = out Bool()
    val result  = out UInt(cfg.xlen bits)
  }

  val w = cfg.xlen
  val combRes = UInt(w bits)
  combRes := 0
  switch(io.op) {
    is(0) { combRes := io.a + io.b }
    is(1) { combRes := io.a - io.b }
    is(2) { combRes := io.a & io.b }
    is(3) { combRes := io.a | io.b }
    is(4) { combRes := io.a ^ io.b }
    is(5) { combRes := (if (cfg.extZba) (io.a |<< 1) + io.b else io.a + io.b) }
    is(6) { combRes := (if (cfg.extZicond) ((io.b === 0) ? U(0, w bits) | io.a) else io.a) }
    is(7) { combRes := (if (cfg.extZicond) ((io.b =/= 0) ? U(0, w bits) | io.a) else io.a) }
    is(8) { combRes := (if (cfg.extM || cfg.extZmmul) (io.a * io.b).resize(w) else U(0, w bits)) }
    is(10) {
      // Branchless GF(2) carry-less multiply (Zbc/Zbkc)
      var acc = U(0, w bits)
      for (i <- 0 until math.min(w, 16)) {
        acc = acc ^ (io.b(i) ? (io.a |<< i).resize(w) | U(0, w bits))
      }
      combRes := acc
    }
    default { combRes := io.a + io.b }
  }

  // Iterative divider: fixed 8-cycle latency when zktMode=True (constant-time), early-out otherwise.
  val divBusy = RegInit(False)
  val divCnt  = Reg(UInt(4 bits)) init(0)
  val divDone = RegInit(False)
  val divRem  = Reg(UInt(w bits)) init(0)
  val divQuo  = Reg(UInt(w bits)) init(0)
  val divDen  = Reg(UInt(w bits)) init(0)
  val divZkt  = RegInit(False)
  val resReg  = Reg(UInt(w bits)) init(0)

  val isDiv = io.op === 9
  divDone := False
  when(io.start && isDiv && !divBusy) {
    divBusy := True
    divCnt  := 0
    divZkt  := io.zktMode || Bool(cfg.zktStrict)
    divDen  := io.b
    divRem  := 0
    divQuo  := io.a
  } elsewhen(divBusy) {
    val step = divCnt + 1
    divCnt := step
    val earlyStop = !divZkt && (divDen === 0 || divQuo < divDen)
    val finished = (step === 8) || earlyStop
    when(finished) {
      divBusy := False
      divDone := True
      resReg  := (divDen === 0) ? U((BigInt(1) << w) - 1, w bits) | divQuo
    } otherwise {
      divQuo := divQuo |>> 1
    }
  } elsewhen(io.start && !isDiv) {
    divDone := True
    resReg  := combRes
  }

  io.busy   := divBusy
  io.done   := divDone
  io.result := resReg
}
