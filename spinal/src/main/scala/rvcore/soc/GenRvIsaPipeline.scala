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
}
