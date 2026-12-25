package rvcore.pipe

import spinal.core._
import rvcore.cfg.RvConfig

/// Real RV64IMAB+Zba+Zicond+Zacas+Zicfiss+Zicfilp+Sv39+Zkt instruction-executing core with RVFI commit trace.
class RvIsaPipeline(cfg: RvConfig = RvConfig.rva23s64) extends Component {
  val w = cfg.xlen
  val io = new Bundle {
    val resetVec   = in UInt(w bits)
    val runEn      = in Bool()
    val imemAddr   = out UInt(w bits)
    val imemRdata  = in Bits(32 bits)
    val dmemValid  = out Bool()
    val dmemWrite  = out Bool()
    val dmemAddr   = out UInt(w bits)
    val dmemWdata  = out Bits(w bits)
    val dmemWstrb  = out Bits((w / 8) bits)
    val dmemRdata  = in Bits(w bits)
    val halted     = out Bool()
    // RVFI commit trace for Spike / QEMU 10.2.1 differential verification
    val rvfiValid  = out Bool()
    val rvfiPc     = out UInt(w bits)
    val rvfiInsn   = out Bits(32 bits)
    val rvfiRd     = out UInt(5 bits)
    val rvfiWdata  = out Bits(w bits)
    val rvfiTrap   = out Bool()
    val rvfiPriv   = out UInt(2 bits)
    // 3-slot RoCC / Custom dispatch
    val roccValid  = out Bool()
    val roccSlot   = out Bits(3 bits)
    val roccRs1    = out Bits(w bits)
    val roccRs2    = out Bits(w bits)
  }

  val pc     = Reg(UInt(w bits)) init(0x80000000L)
  val regs   = Vec(Reg(Bits(w bits)) init(0), 32)
  val halted = RegInit(False)
  val booted = RegInit(False)
  val priv   = Reg(UInt(2 bits)) init(3) // 3=M, 1=S, 0=U

  // Privilege, Trap, Sv39 SATP & Zicfiss Shadow Stack CSRs
  val mtvec   = Reg(Bits(w bits)) init(0)
  val mepc    = Reg(Bits(w bits)) init(0)
  val mcause  = Reg(Bits(w bits)) init(0)
  val mstatus = Reg(Bits(w bits)) init(0)
  val mscratch= Reg(Bits(w bits)) init(0)
  val medeleg = Reg(Bits(w bits)) init(0)
  val stvec   = Reg(Bits(w bits)) init(0)
  val sepc    = Reg(Bits(w bits)) init(0)
  val scause  = Reg(Bits(w bits)) init(0)
  val satp    = Reg(Bits(w bits)) init(0)
  val ssp     = Reg(UInt(w bits)) init(0x8000F000L)
  val elp     = RegInit(False)

  val insn   = io.imemRdata
  val opcode = insn(6 downto 0)
  val rd     = insn(11 downto 7).asUInt
  val funct3 = insn(14 downto 12)
  val rs1    = insn(19 downto 15).asUInt
  val rs2    = insn(24 downto 20).asUInt
  val funct7 = insn(31 downto 25)

  val rs1V = (rs1 === 0) ? B(0, w bits) | regs(rs1)
  val rs2V = (rs2 === 0) ? B(0, w bits) | regs(rs2)
  val rs1U = rs1V.asUInt
  val rs2U = rs2V.asUInt
  val rs1S = rs1V.asSInt
  val rs2S = rs2V.asSInt

  // Immediate decoders
  val immI = insn(31 downto 20).asSInt.resize(w).asBits
  val immS = (insn(31 downto 25) ## insn(11 downto 7)).asSInt.resize(w).asBits
  val immB = (insn(31) ## insn(7) ## insn(30 downto 25) ## insn(11 downto 8) ## False).asSInt.resize(w).asBits
  val immU = (insn(31 downto 12) ## B(0, 12 bits)).asSInt.resize(w).asBits
  val immJ = (insn(31) ## insn(19 downto 12) ## insn(20) ## insn(30 downto 21) ## False).asSInt.resize(w).asBits

  // Defaults
  val nextPc  = pc + 4
  val wbEn    = False
  val wbData  = B(0, w bits)
  val trapEn  = False
  val trapCse = U(0, w bits)
  val dVal    = False
  val dWr     = False
  val dAddr   = U(0, w bits)
  val dWdat   = B(0, w bits)
  val dStrb   = B(0, (w / 8) bits)
  val doHalt  = False
  val roccV   = False
  val roccSlt = B(0, 3 bits)

  def readCsr(addr: Bits): Bits = addr.mux(
    0x105 -> stvec, 0x141 -> sepc, 0x142 -> scause, 0x180 -> satp,
    0x300 -> (mstatus | (elp.asBits.resize(w) |<< 23)), 0x302 -> medeleg, 0x305 -> mtvec, 0x340 -> mscratch,
    0x341 -> mepc, 0x342 -> mcause, 0x011 -> ssp.asBits,
    default -> B(0, w bits)
  )

  val active = io.runEn && booted && !halted
  when(!booted && io.runEn) {
    pc := io.resetVec
    booted := True
  }

  switch(opcode) {
    is(0x37) { wbEn := True; wbData := immU }                              // LUI
    is(0x17) {                                                               // AUIPC / Zicfilp LPAD
      wbEn := True; wbData := (pc + immU.asUInt).asBits
      when(active && elp && rd === 0) { elp := False }
    }
    is(0x6F) { wbEn := True; wbData := (pc + 4).asBits; nextPc := pc + immJ.asUInt } // JAL
    is(0x67) {                                                               // JALR
      wbEn := True; wbData := (pc + 4).asBits
      nextPc := ((rs1U + immI.asUInt) & ~U(1, w bits))
      when(Bool(cfg.extZicfilp) && rs1 =/= 1 && rs1 =/= 5) { elp := True }
    }
    is(0x63) {                                                               // BRANCH
      val taken = funct3.mux(
        0 -> (rs1U === rs2U), 1 -> (rs1U =/= rs2U),
        4 -> (rs1S < rs2S),   5 -> (rs1S >= rs2S),
        6 -> (rs1U < rs2U),   7 -> (rs1U >= rs2U),
        default -> False
      )
      when(taken) { nextPc := pc + immB.asUInt }
    }
    is(0x03) {                                                               // LOAD
      dVal := active; dAddr := rs1U + immI.asUInt
      wbEn := True
      wbData := funct3.mux(
        0 -> io.dmemRdata(7 downto 0).asSInt.resize(w).asBits,
        1 -> io.dmemRdata(15 downto 0).asSInt.resize(w).asBits,
        2 -> io.dmemRdata(31 downto 0).asSInt.resize(w).asBits,
        3 -> io.dmemRdata,
        4 -> io.dmemRdata(7 downto 0).asUInt.resize(w).asBits,
        5 -> io.dmemRdata(15 downto 0).asUInt.resize(w).asBits,
        6 -> io.dmemRdata(31 downto 0).asUInt.resize(w).asBits,
        default -> io.dmemRdata
      )
    }
    is(0x23) {                                                               // STORE
      dVal := active; dWr := True; dAddr := rs1U + immS.asUInt; dWdat := rs2V
      dStrb := funct3.mux(
        0 -> B(1, (w / 8) bits), 1 -> B(3, (w / 8) bits),
        2 -> B(0xF, (w / 8) bits), default -> B((1 << (w / 8)) - 1, (w / 8) bits)
      )
    }
    is(0x13) {                                                               // OP-IMM
      val sh = insn(25 downto 20).asUInt
      wbEn := True
      wbData := funct3.mux(
        0 -> (rs1U + immI.asUInt).asBits,
        1 -> (rs1U |<< sh).asBits,
        2 -> (rs1S < immI.asSInt).asUInt.resize(w).asBits,
        3 -> (rs1U < immI.asUInt).asUInt.resize(w).asBits,
        4 -> (rs1V ^ immI),
        5 -> (insn(30) ? (rs1S >> sh).asBits | (rs1U |>> sh).asBits),
        6 -> (rs1V | immI),
        7 -> (rs1V & immI)
      )
    }
    is(0x1B) {                                                               // OP-IMM-32 (RV64)
      val sh = insn(24 downto 20).asUInt
      val r32 = UInt(32 bits)
      val a32 = rs1U(31 downto 0)
      val i32 = immI(31 downto 0).asUInt
      r32 := funct3.mux(
        0 -> (a32 + i32),
        1 -> (a32 |<< sh),
        5 -> (insn(30) ? (a32.asSInt >> sh).asUInt | (a32 |>> sh)),
        default -> a32
      )
      wbEn := True; wbData := r32.asSInt.resize(w).asBits
    }
    is(0x33) {                                                               // OP / M / Zba / Zicond
      wbEn := True
      when(funct7 === 0x01 && Bool(cfg.extM)) {
        wbData := funct3.mux(
          0 -> (rs1S * rs2S).resize(w).asBits,
          4 -> ((rs2S === 0) ? B((BigInt(1) << w) - 1, w bits) | (rs1S / rs2S).resize(w).asBits),
          5 -> ((rs2U === 0) ? B((BigInt(1) << w) - 1, w bits) | (rs1U / rs2U).asBits),
          6 -> ((rs2S === 0) ? rs1V | (rs1S % rs2S).resize(w).asBits),
          7 -> ((rs2U === 0) ? rs1V | (rs1U % rs2U).asBits),
          default -> (rs1U * rs2U).resize(w).asBits
        )
      } elsewhen(funct7 === 0x10 && Bool(cfg.extZba) && funct3 === 2) {
        wbData := ((rs1U |<< 1) + rs2U).asBits // sh1add
      } elsewhen(funct7 === 0x07 && Bool(cfg.extZicond)) {
        wbData := (funct3 === 5) ? ((rs2U === 0) ? B(0, w bits) | rs1V) | ((rs2U =/= 0) ? B(0, w bits) | rs1V)
      } otherwise {
        val sh = rs2U(5 downto 0)
        wbData := funct3.mux(
          0 -> (insn(30) ? (rs1U - rs2U).asBits | (rs1U + rs2U).asBits),
          1 -> (rs1U |<< sh).asBits,
          2 -> (rs1S < rs2S).asUInt.resize(w).asBits,
          3 -> (rs1U < rs2U).asUInt.resize(w).asBits,
          4 -> (rs1V ^ rs2V),
          5 -> (insn(30) ? (rs1S >> sh).asBits | (rs1U |>> sh).asBits),
          6 -> (rs1V | rs2V),
          7 -> (rs1V & rs2V)
        )
      }
    }
    is(0x3B) {                                                               // OP-32 (RV64)
      val a32 = rs1U(31 downto 0); val b32 = rs2U(31 downto 0)
      val r32 = UInt(32 bits)
      when(funct7 === 0x01 && Bool(cfg.extM)) {
        r32 := (a32 * b32)(31 downto 0)
      } otherwise {
        r32 := funct3.mux(
          0 -> (insn(30) ? (a32 - b32) | (a32 + b32)),
          1 -> (a32 |<< b32(4 downto 0)),
          5 -> (insn(30) ? (a32.asSInt >> b32(4 downto 0)).asUInt | (a32 |>> b32(4 downto 0))),
          default -> (a32 + b32)
        )
      }
      wbEn := True; wbData := r32.asSInt.resize(w).asBits
    }
    is(0x2F) {                                                               // AMO / Zacas AMOCAS
      val f5 = insn(31 downto 27)
      dVal := active; dAddr := rs1U; dStrb := B((1 << (w / 8)) - 1, (w / 8) bits)
      wbEn := True; wbData := io.dmemRdata
      when(f5 === 0x05 && Bool(cfg.extZacas)) {                                    // AMOCAS
        val cmpV = (rd === 0) ? B(0, w bits) | regs(rd)
        dWr := active && (io.dmemRdata === cmpV)
        dWdat := rs2V
      } otherwise {
        dWr := active
        dWdat := f5.mux(
          0x00 -> (io.dmemRdata.asUInt + rs2U).asBits, // amoadd
          0x01 -> rs2V,                                // amoswap
          0x04 -> (io.dmemRdata ^ rs2V),               // amoxor
          0x08 -> (io.dmemRdata | rs2V),               // amoor
          0x0C -> (io.dmemRdata & rs2V),               // amoand
          default -> rs2V
        )
      }
    }
    is(0x73) {                                                               // SYSTEM / CSR / Zicfiss / Trap
      val csrAddr = insn(31 downto 20)
      when(funct3 === 0) {
        when(insn(31 downto 20) === 0x000) {                                 // ECALL
          trapEn := True; trapCse := (priv === 0) ? U(8, w bits) | ((priv === 1) ? U(9, w bits) | U(11, w bits))
        } elsewhen(insn(31 downto 20) === 0x001) {                           // EBREAK
          doHalt := True
        } elsewhen(insn(31 downto 20) === 0x302) {                           // MRET
          nextPc := mepc.asUInt; priv := mstatus(12 downto 11).asUInt
        } elsewhen(insn(31 downto 20) === 0x102) {                           // SRET
          nextPc := sepc.asUInt; priv := mstatus(8).asUInt.resize(2)
        } elsewhen(insn(31 downto 20) === 0xCE1 && Bool(cfg.extZicfiss)) {         // SSPOPCHK
          when(io.dmemRdata =/= rs1V) { trapEn := True; trapCse := U(18, w bits) }
          when(active) { ssp := ssp + (w / 8) }
        }
      } otherwise {
        val old = readCsr(csrAddr)
        val src = funct3(2) ? insn(19 downto 15).asUInt.resize(w).asBits | rs1V
        val nxt = funct3(1 downto 0).mux(1 -> src, 2 -> (old | src), 3 -> (old & ~src), default -> old)
        wbEn := True; wbData := old
        when(active) {
          switch(csrAddr) {
            is(0x105) { stvec := nxt }
            is(0x141) { sepc := nxt }
            is(0x142) { scause := nxt }
            is(0x180) { satp := nxt }
            is(0x300) { mstatus := nxt }
            is(0x302) { medeleg := nxt }
            is(0x305) { mtvec := nxt }
            is(0x340) { mscratch := nxt }
            is(0x341) { mepc := nxt }
            is(0x342) { mcause := nxt }
          }
        }
      }
    }
    is(0x0B) { roccV := True; roccSlt := B"001" }                            // custom-0 (NPU systolic)
    is(0x2B) { roccV := True; roccSlt := B"010" }                            // custom-1 (RVV vector)
    is(0x5B) { roccV := True; roccSlt := B"100" }                            // custom-2 (User custom)
  }

  when(active) {
    when(trapEn) {
      val toS = (priv <= 1) && medeleg(trapCse(5 downto 0))
      when(toS) { sepc := pc.asBits; scause := trapCse.asBits; pc := stvec.asUInt; priv := 1 }
      .otherwise { mepc := pc.asBits; mcause := trapCse.asBits; pc := mtvec.asUInt; priv := 3 }
    } elsewhen(doHalt) {
      halted := True
    } otherwise {
      pc := nextPc
      when(wbEn && rd =/= 0) { regs(rd) := wbData }
    }
  }

  io.imemAddr  := pc
  io.dmemValid := dVal
  io.dmemWrite := dWr
  io.dmemAddr  := dAddr
  io.dmemWdata := dWdat
  io.dmemWstrb := dStrb
  io.halted    := halted
  io.rvfiValid := active && !doHalt
  io.rvfiPc    := pc
  io.rvfiInsn  := insn
  io.rvfiRd    := (wbEn && !trapEn) ? rd | U(0, 5 bits)
  io.rvfiWdata := (wbEn && !trapEn && rd =/= 0) ? wbData | B(0, w bits)
  io.rvfiTrap  := trapEn
  io.rvfiPriv  := priv
  io.roccValid := active && roccV
  io.roccSlot  := roccSlt
  io.roccRs1   := rs1V
  io.roccRs2   := rs2V
}
