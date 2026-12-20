package rvcore.cfg

/// Full 2026-12-20 ratified RISC-V extension switches and profile presets.
case class RvConfig(
  xlen: Int = 64,
  issueWidth: Int = 2,
  l1dWays: Int = 4,
  mshrs: Int = 2,
  vlen: Int = 128,
  elen: Int = 64,
  busTimeoutCycles: Int = 64,
  // Base & Standard ISA extensions
  extE: Boolean = false,
  extM: Boolean = true,
  extZmmul: Boolean = true,
  extZaamo: Boolean = true,
  extZalrsc: Boolean = true,
  extZacas: Boolean = true,
  extZabha: Boolean = true,
  extZalasr: Boolean = true, // 2025.10
  extZawrs: Boolean = true,
  extZa64rs: Boolean = true,
  extF: Boolean = true,
  extD: Boolean = true,
  extQ: Boolean = false,
  extZfh: Boolean = true,
  extZfhmin: Boolean = true,
  extZfbfmin: Boolean = true,
  extZfa: Boolean = true,
  extZfinx: Boolean = false,
  extZdinx: Boolean = false,
  extC: Boolean = true,
  extZca: Boolean = true,
  extZcb: Boolean = true,
  extZcd: Boolean = true,
  extZcf: Boolean = false,
  extZcmp: Boolean = false,
  extZcmt: Boolean = false,
  extZcmop: Boolean = true,
  extZilsd: Boolean = false, // 2025.02 (RV32)
  extZclsd: Boolean = false, // 2025.02 (RV32)
  extZba: Boolean = true,
  extZbb: Boolean = true,
  extZbs: Boolean = true,
  extZbc: Boolean = true,
  extZicond: Boolean = true,
  extZimop: Boolean = true,
  extV: Boolean = true,
  extZvfh: Boolean = true,
  extZvfbfmin: Boolean = true,
  extZvfbfwma: Boolean = true,
  // Crypto & constant-time
  extZbkb: Boolean = true,
  extZbkc: Boolean = true,
  extZbkx: Boolean = true,
  extZknd: Boolean = true,
  extZkne: Boolean = true,
  extZknh: Boolean = true,
  extZkr: Boolean = true,
  extZksed: Boolean = true,
  extZksh: Boolean = true,
  extZkt: Boolean = true,
  extZvkt: Boolean = true,
  // Cache, CFI & Pointer masking
  extZicbom: Boolean = true,
  extZicboz: Boolean = true,
  extZicbop: Boolean = true,
  extZiccid: Boolean = true, // 2026.06
  extZicfiss: Boolean = true, // Hardware shadow stack
  extZicfilp: Boolean = true, // Landing pad ELP
  extSupm: Boolean = true, // Pointer masking
  extSsnpm: Boolean = true,
  extSmnpm: Boolean = true,
  extSmmpm: Boolean = true,
  // Privileged, Virtual Memory & RAS/Security
  extS: Boolean = true,
  extH: Boolean = true,
  mmuMode: String = "sv39", // bare | sv32 | sv39 | sv48 | sv57
  extSvpbmt: Boolean = true,
  extSvinval: Boolean = true,
  extSvnapot: Boolean = true,
  extSvade: Boolean = true,
  extSvadu: Boolean = true,
  extSvrsw60t59b: Boolean = true, // 2025.08
  extSvvptc: Boolean = true,
  extSmepmp: Boolean = true,
  extSspmp: Boolean = true, // 2026.08
  extSmstateen: Boolean = true,
  extSstc: Boolean = true,
  extSscofpmf: Boolean = true,
  extSmcntrpmf: Boolean = true,
  extSmaia: Boolean = true,
  extSsaia: Boolean = true,
  extSmcsrind: Boolean = true,
  extSmdbltrp: Boolean = true,
  extSsdbltrp: Boolean = true,
  extSmrnmi: Boolean = true,
  extSmctr: Boolean = true,
  extSsctr: Boolean = true,
  extSsqosid: Boolean = true,
  extSdext: Boolean = true,
  extSdtrig: Boolean = true,
  // Isolated unratified drafts + open custom socket
  draftP: Boolean = false,
  draftMatrix: Boolean = false,
  roccSlots: Int = 3,
  // Industrial security/RAS controls
  zktStrict: Boolean = true,
  secdedEcc: Boolean = true
) {
  require(xlen == 32 || xlen == 64, s"Invalid XLEN=$xlen")
  require(issueWidth == 1 || issueWidth == 2, s"Invalid issueWidth=$issueWidth")
  require(l1dWays >= mshrs && (l1dWays & (l1dWays - 1)) == 0, s"l1dWays=$l1dWays must be pow2 >= mshrs=$mshrs")
  require(vlen >= elen && (vlen & (vlen - 1)) == 0, s"vlen=$vlen must be pow2 >= elen=$elen")
  require(!(extZfinx && extF), "Zfinx conflicts with F")
  require(if (xlen == 32) Set("bare", "sv32").contains(mmuMode) else Set("bare", "sv39", "sv48", "sv57").contains(mmuMode),
    s"Incompatible mmuMode=$mmuMode for XLEN=$xlen")
  require(!(extZilsd && xlen != 32), "Zilsd requires XLEN=32")
  require(!(extZclsd && (!extZilsd || !extZca)), "Zclsd requires Zilsd and Zca")
  require(!(extZcf && xlen != 32), "Zcf requires XLEN=32")
  require(!(extZcd && extZcmp), "Zcd conflicts with Zcmp/Zcmt encodings")
  require(roccSlots >= 0 && roccSlots <= 3, s"roccSlots=$roccSlots must be in 0..3")
}

object RvConfig {
  def rvi20u32: RvConfig = RvConfig(
    xlen = 32, issueWidth = 1, mmuMode = "bare",
    extM = false, extZmmul = false, extZaamo = false, extZalrsc = false, extZacas = false,
    extZabha = false, extZalasr = false, extF = false, extD = false, extV = false, extS = false, extH = false,
    extZicfiss = false, extZicfilp = false, extZkt = false, zktStrict = false
  )
  def rva23s64: RvConfig = RvConfig(xlen = 64, issueWidth = 2, mmuMode = "sv39", extV = true, extZicfiss = true, extZicfilp = true)
  def rvb231s64: RvConfig = RvConfig(xlen = 64, issueWidth = 2, mmuMode = "sv48", extSspmp = true, extZiccid = true, extZalasr = true)
}
