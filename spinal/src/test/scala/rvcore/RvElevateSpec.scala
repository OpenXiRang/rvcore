package rvcore

import org.scalatest.flatspec.AnyFlatSpec
import rvcore.cfg.RvConfig

class RvElevateSpec extends AnyFlatSpec {
  "RvConfig" should "accept 4-wide OoO, 256-bit RVV, 4x4 matrix, and H-extension" in {
    val cfg = RvConfig.rvb231s64
    assert(cfg.issueWidth == 4)
    assert(cfg.oooRobEntries == 32)
    assert(cfg.vlen == 256)
    assert(cfg.matrixTile == 4)
    assert(cfg.extHypervisor)
  }

  it should "reject invalid issueWidth, non-pow2 ROB, and invalid matrixTile" in {
    assertThrows[IllegalArgumentException](RvConfig(issueWidth = 5))
    assertThrows[IllegalArgumentException](RvConfig(oooRobEntries = 12))
    assertThrows[IllegalArgumentException](RvConfig(matrixTile = 3))
  }
}
