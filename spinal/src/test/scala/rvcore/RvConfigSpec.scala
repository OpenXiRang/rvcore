package rvcore

import org.scalatest.funsuite.AnyFunSuite
import rvcore.cfg.{CoreTier, MulDivMode, RvConfig}
import rvcore.soc.RvSupersetCore
import spinal.core.{SpinalConfig, SystemVerilog}

class RvConfigSpec extends AnyFunSuite {
  test("valid profiles and composed tiers elaborate cleanly") {
    val sc = SpinalConfig(mode = SystemVerilog, targetDirectory = "/tmp/rv_test_rtl")
    sc.generate(new RvSupersetCore(RvConfig.rvi20u32))
    sc.generate(new RvSupersetCore(RvConfig.rva23s64))
    sc.generate(new RvSupersetCore(RvConfig.rvb231s64))
    val custom = (RvConfig.WithTier(CoreTier.Medium) ++ RvConfig.WithTargetMhz(200) ++ RvConfig.WithConstantTime(false))(RvConfig())
    assert(custom.tier == CoreTier.Medium && custom.pipeStages >= 5 && custom.mulDivMode == MulDivMode.Radix4Balanced)
    sc.generate(new RvSupersetCore(custom))
  }

  test("dual-barrier rejects illegal configurations") {
    assertThrows[IllegalArgumentException] { RvConfig(xlen = 32, mmuMode = "sv39") }
    assertThrows[IllegalArgumentException] { RvConfig(extZfinx = true, extF = true) }
    assertThrows[IllegalArgumentException] { RvConfig(l1dWays = 3, mshrs = 2) }
    assertThrows[IllegalArgumentException] { RvConfig(xlen = 64, extZilsd = true) }
    assertThrows[IllegalArgumentException] { RvConfig(tier = CoreTier.Tiny, issueWidth = 2) }
    assertThrows[IllegalArgumentException] { RvConfig(targetMhz = 400, pipeStages = 4) }
    assertThrows[IllegalArgumentException] { RvConfig(zktStrict = true, extZkt = true, mulDivMode = MulDivMode.Radix4Balanced) }
  }
}
