package rvcore.soc

import spinal.core._
import rvcore.cfg.RvConfig
import rvcore.pipe.RvIsaPipeline

object GenRvIsaPipeline extends App {
  val outDir = if (args.nonEmpty) args(0) else "../rtl"
  SpinalConfig(
    mode = SystemVerilog,
    targetDirectory = outDir,
    defaultConfigForClockDomains = ClockDomainConfig(resetKind = SYNC, resetActiveLevel = LOW)
  ).generate(new RvIsaPipeline(RvConfig.rva23s64))
  val svPath = java.nio.file.Paths.get(outDir, "RvIsaPipeline.sv")
  val lines = java.nio.file.Files.readAllLines(svPath)
  val sb = new StringBuilder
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
  java.nio.file.Files.writeString(svPath, sb.toString)
}
