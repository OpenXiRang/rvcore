package rvcore.cfg

/// RocketChip-class orthogonal area/IPC tier (Strategy + Factory).
sealed trait CoreTier
object CoreTier {
  case object Tiny   extends CoreTier
  case object Little extends CoreTier
  case object Medium extends CoreTier
  case object Big    extends CoreTier
  case object Huge   extends CoreTier
}

/// Pluggable multiply/divide execution strategy.
sealed trait MulDivMode
object MulDivMode {
  case object IterativeArea  extends MulDivMode
  case object Radix4Balanced extends MulDivMode
  case object PipelinedFast  extends MulDivMode
  case object ConstantTimeSec extends MulDivMode
}

/// Full 2026-12-20 ratified RISC-V extension switches and profile presets.
case class RvConfig(
  tier: CoreTier = CoreTier.Big,
  targetMhz: Int = 150,
  pipeStages: Int = 5,
  mulDivMode: MulDivMode = MulDivMode.ConstantTimeSec,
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
  secdedEcc: Boolean = true,
  oooRobEntries: Int = 16,
  matrixTile: Int = 4,
  extHypervisor: Boolean = true
) {
  require(xlen == 32 || xlen == 64, s"Invalid XLEN=$xlen")
  require(issueWidth >= 1 && issueWidth <= 4, s"Invalid issueWidth=$issueWidth")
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
  require(targetMhz >= 50 && targetMhz <= 3400, s"targetMhz=$targetMhz out of range [50, 3400]")
  require(pipeStages >= 3 && pipeStages <= 12, s"pipeStages=$pipeStages out of range [3, 12]")
  require(!(tier == CoreTier.Tiny && issueWidth > 1), "Tiny tier must be single-issue")
  require(oooRobEntries >= 8 && (oooRobEntries & (oooRobEntries - 1)) == 0, s"oooRobEntries must be pow2 >= 8")
  require(matrixTile == 2 || matrixTile == 4, s"Invalid matrixTile=$matrixTile")
  require(!(targetMhz > 200 && pipeStages < 6), s"targetMhz=$targetMhz requires pipeStages >= 6")
  require(!(zktStrict && extZkt && mulDivMode != MulDivMode.ConstantTimeSec), "zktStrict requires ConstantTimeSec divider")
}

/// Endo-monoid configuration combinator (Diplomacy/Cake-inspired transform composition).
final case class RvTransform(applyFn: RvConfig => RvConfig) {
  def apply(c: RvConfig): RvConfig = applyFn(c)
  def ++(next: RvTransform): RvTransform = RvTransform(c => next.applyFn(applyFn(c)))
}

object RvConfig {
  def WithTier(t: CoreTier): RvTransform = RvTransform { c =>
    t match {
      case CoreTier.Tiny   => rvi20u32.copy(targetMhz = c.targetMhz, pipeStages = math.max(3, c.pipeStages))
      case CoreTier.Little => c.copy(tier = CoreTier.Little, xlen = 32, issueWidth = 1, l1dWays = 2, mshrs = 1, mmuMode = "sv32", extV = false, extD = false, extH = false, extZicfiss = false, extZicfilp = false, pipeStages = math.max(4, c.pipeStages))
      case CoreTier.Medium => c.copy(tier = CoreTier.Medium, xlen = 64, issueWidth = 2, l1dWays = 4, mshrs = 2, mmuMode = "sv39", extV = false, pipeStages = math.max(5, c.pipeStages))
      case CoreTier.Big    => rva23s64.copy(targetMhz = c.targetMhz, pipeStages = math.max(5, c.pipeStages))
      case CoreTier.Huge   => rvb231s64.copy(targetMhz = c.targetMhz, pipeStages = math.max(7, c.pipeStages))
    }
  }
  def WithTargetMhz(mhz: Int): RvTransform = RvTransform { c =>
    val stages = if (mhz <= 100) 4 else if (mhz <= 200) 5 else if (mhz <= 1000) 7 else 10
    c.copy(targetMhz = mhz, pipeStages = math.max(c.pipeStages, stages))
  }
  def WithConstantTime(strict: Boolean): RvTransform = RvTransform { c =>
    c.copy(extZkt = strict, zktStrict = strict, mulDivMode = if (strict) MulDivMode.ConstantTimeSec else MulDivMode.Radix4Balanced)
  }
  def rvi20u32: RvConfig = RvConfig(
    tier = CoreTier.Tiny, targetMhz = 100, pipeStages = 3, mulDivMode = MulDivMode.IterativeArea,
    xlen = 32, issueWidth = 1, mmuMode = "bare",
    extM = false, extZmmul = false, extZaamo = false, extZalrsc = false, extZacas = false,
    extZabha = false, extZalasr = false, extF = false, extD = false, extV = false, extS = false, extH = false,
    extZicfiss = false, extZicfilp = false, extZkt = false, zktStrict = false
  )
  def rva23s64: RvConfig = RvConfig(tier = CoreTier.Big, targetMhz = 150, pipeStages = 5, xlen = 64, issueWidth = 2, mmuMode = "sv39", extV = true, extZicfiss = true, extZicfilp = true)
  def rvb231s64: RvConfig = RvConfig(tier = CoreTier.Huge, targetMhz = 1000, pipeStages = 8, l1dWays = 4, mshrs = 4, vlen = 256, xlen = 64, issueWidth = 4, oooRobEntries = 32, mmuMode = "sv48", extSspmp = true, extZiccid = true, extZalasr = true)
}
