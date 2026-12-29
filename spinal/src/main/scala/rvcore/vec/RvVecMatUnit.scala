package rvcore.vec

import spinal.core._
import rvcore.cfg.RvConfig

/// RVV 1.0 SIMD Vector ALU + 4x4 INT8->INT32 Matrix MAC unit (SpinalHDL).
class RvVecMatUnit(val cfg: RvConfig = RvConfig.rva23s64) extends Component {
  val lanes = cfg.vlen / 32
  val tile  = cfg.matrixTile

  val io = new Bundle {
    val vecValid  = in  Bool()
    val vecOp     = in  UInt(3 bits)
    val vecA      = in  Vec(UInt(32 bits), lanes)
    val vecB      = in  Vec(UInt(32 bits), lanes)
    val vecC      = in  Vec(UInt(32 bits), lanes)
    val vecOut    = out Vec(UInt(32 bits), lanes)
    val vecDone   = out Bool()
    val mmaStart  = in  Bool()
    val mmaA      = in  Vec(SInt(8 bits), tile * tile)
    val mmaB      = in  Vec(SInt(8 bits), tile * tile)
    val mmaAccIn  = in  Vec(SInt(32 bits), tile * tile)
    val mmaDone   = out Bool()
    val mmaAccOut = out Vec(SInt(32 bits), tile * tile)
  }

  val vOutR  = Vec(RegInit(U(0, 32 bits)), lanes)
  val vDoneR = RegNext(io.vecValid, init = False)
  when(io.vecValid) {
    for (i <- 0 until lanes) {
      val mulLo = (io.vecA(i) * io.vecB(i)).resize(32)
      vOutR(i) := io.vecOp.mux(
        0 -> (io.vecA(i) + io.vecB(i)),
        1 -> (io.vecA(i) - io.vecB(i)),
        2 -> mulLo,
        3 -> (io.vecC(i) + mulLo),
        4 -> (io.vecA(i) ^ io.vecB(i)),
        default -> (io.vecA(i) + io.vecB(i))
      )
    }
  }
  io.vecOut  := vOutR
  io.vecDone := vDoneR

  val mOutR  = Vec(RegInit(S(0, 32 bits)), tile * tile)
  val mDoneR = RegNext(io.mmaStart, init = False)
  when(io.mmaStart) {
    for (r <- 0 until tile; c <- 0 until tile) {
      var sum: SInt = io.mmaAccIn(r * tile + c)
      for (k <- 0 until tile) {
        sum = sum + (io.mmaA(r * tile + k) * io.mmaB(k * tile + c)).resize(32)
      }
      mOutR(r * tile + c) := sum
    }
  }
  io.mmaAccOut := mOutR
  io.mmaDone   := mDoneR
}
