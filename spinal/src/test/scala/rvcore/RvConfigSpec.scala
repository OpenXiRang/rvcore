package rvcore

import org.scalatest.funsuite.AnyFunSuite
import rvcore.cfg.RvConfig
import rvcore.soc.RvSupersetCore
import spinal.core.{SpinalConfig, SystemVerilog}

class RvConfigSpec extends AnyFunSuite {
  test("valid profiles elaborate cleanly") {
    val sc = SpinalConfig(mode = SystemVerilog, targetDirectory = "/tmp/rv_test_rtl")
    sc.generate(new RvSupersetCore(RvConfig.rvi20u32))
    sc.generate(new RvSupersetCore(RvConfig.rva23s64))
    sc.generate(new RvSupersetCore(RvConfig.rvb231s64))
  }

  test("dual-barrier rejects illegal configurations") {
    assertThrows[IllegalArgumentException] { RvConfig(xlen = 32, mmuMode = "sv39") }
    assertThrows[IllegalArgumentException] { RvConfig(extZfinx = true, extF = true) }
    assertThrows[IllegalArgumentException] { RvConfig(l1dWays = 3, mshrs = 2) }
    assertThrows[IllegalArgumentException] { RvConfig(xlen = 64, extZilsd = true) }
  }
}
