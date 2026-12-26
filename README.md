<div align="center">

<h1>rvcore</h1>

<a href="https://github.com/OpenXiRang/xrspec"><img alt="spec" src="https://img.shields.io/badge/spec-v2.0.0-2E3440?style=flat-square"></a>
<img alt="lang" src="https://img.shields.io/badge/lang-BSV+Chisel%207-4C6A92?style=flat-square">
<a href="LICENSE-MIT"><img alt="MIT" src="https://img.shields.io/badge/MIT-5E81AC?style=flat-square"></a>
<a href="LICENSE-APACHE"><img alt="Apache-2.0" src="https://img.shields.io/badge/Apache--2.0-6D8CB5?style=flat-square"></a>
<a href="LICENSE-MULAN"><img alt="MulanPSL-2.0" src="https://img.shields.io/badge/MulanPSL--2.0-8FC6D6?style=flat-square"></a>

<sub>RISC-V RV32IMAC (BSV, Sv32/PMP, 3-SBI &amp; 3-PDK GDSII) and RV64GCB+V+Crypto (Chisel 7 split-SV, coherent CoreSocket, Sv39 Spike lockstep).</sub>

</div>

<hr>

<h3>Configuration</h3>

<div align="center">
<table>
<tr><th align="center" valign="middle"><small>Knob</small></th><th align="center" valign="middle"><small>Default</small></th><th align="center" valign="middle"><small>Type / Domain</small></th><th align="center" valign="middle"><small>Description</small></th></tr>
<tr><td align="center" valign="middle"><small><code>mul</code></small></td><td align="center" valign="middle"><small><code>True</code></small></td><td align="center" valign="middle"><small><code>bool</code></small></td><td align="center" valign="middle"><small>Feature toggle mul</small></td></tr>
<tr><td align="center" valign="middle"><small><code>amo</code></small></td><td align="center" valign="middle"><small><code>False</code></small></td><td align="center" valign="middle"><small><code>bool</code></small></td><td align="center" valign="middle"><small>Feature toggle amo</small></td></tr>
<tr><td align="center" valign="middle"><small><code>smode</code></small></td><td align="center" valign="middle"><small><code>False</code></small></td><td align="center" valign="middle"><small><code>bool</code></small></td><td align="center" valign="middle"><small>Feature toggle smode</small></td></tr>
<tr><td align="center" valign="middle"><small><code>mmu</code></small></td><td align="center" valign="middle"><small><code>False</code></small></td><td align="center" valign="middle"><small><code>bool</code></small></td><td align="center" valign="middle"><small>Feature toggle mmu</small></td></tr>
<tr><td align="center" valign="middle"><small><code>rvfi</code></small></td><td align="center" valign="middle"><small><code>False</code></small></td><td align="center" valign="middle"><small><code>bool</code></small></td><td align="center" valign="middle"><small>Feature toggle rvfi</small></td></tr>
<tr><td align="center" valign="middle"><small><code>imsic</code></small></td><td align="center" valign="middle"><small><code>False</code></small></td><td align="center" valign="middle"><small><code>bool</code></small></td><td align="center" valign="middle"><small>Feature toggle imsic</small></td></tr>
<tr><td align="center" valign="middle"><small><code>zicbom</code></small></td><td align="center" valign="middle"><small><code>False</code></small></td><td align="center" valign="middle"><small><code>bool</code></small></td><td align="center" valign="middle"><small>Feature toggle zicbom</small></td></tr>
<tr><td align="center" valign="middle"><small><code>sdtrig</code></small></td><td align="center" valign="middle"><small><code>False</code></small></td><td align="center" valign="middle"><small><code>bool</code></small></td><td align="center" valign="middle"><small>Feature toggle sdtrig</small></td></tr>
<tr><td align="center" valign="middle"><small><code>pma</code></small></td><td align="center" valign="middle"><small><code>False</code></small></td><td align="center" valign="middle"><small><code>bool</code></small></td><td align="center" valign="middle"><small>Feature toggle pma</small></td></tr>
</table>
</div>

<details>
<summary><sub>Register Map</sub></summary>

<br />

<div align="center">
<table>
<tr><th align="center" valign="middle"><small>Offset</small></th><th align="center" valign="middle"><small>Register</small></th><th align="center" valign="middle"><small>Description</small></th></tr>
<tr><td align="center" valign="middle"><small><code>0x300</code></small></td><td align="center" valign="middle"><small><code>mstatus</code></small></td><td align="center" valign="middle"><small>machine status</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x301</code></small></td><td align="center" valign="middle"><small><code>misa</code></small></td><td align="center" valign="middle"><small>extensions, read only in this implementation</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x302</code></small></td><td align="center" valign="middle"><small><code>medeleg</code></small></td><td align="center" valign="middle"><small>exception delegation to supervisor</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x303</code></small></td><td align="center" valign="middle"><small><code>mideleg</code></small></td><td align="center" valign="middle"><small>interrupt delegation to supervisor</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x304</code></small></td><td align="center" valign="middle"><small><code>mie</code></small></td><td align="center" valign="middle"><small>interrupt enable</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x305</code></small></td><td align="center" valign="middle"><small><code>mtvec</code></small></td><td align="center" valign="middle"><small>trap vector base and mode</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x340</code></small></td><td align="center" valign="middle"><small><code>mscratch</code></small></td><td align="center" valign="middle"><small>scratch register for the trap handler</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x341</code></small></td><td align="center" valign="middle"><small><code>mepc</code></small></td><td align="center" valign="middle"><small>exception program counter</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x342</code></small></td><td align="center" valign="middle"><small><code>mcause</code></small></td><td align="center" valign="middle"><small>trap cause</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x343</code></small></td><td align="center" valign="middle"><small><code>mtval</code></small></td><td align="center" valign="middle"><small>bad address or instruction</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x344</code></small></td><td align="center" valign="middle"><small><code>mip</code></small></td><td align="center" valign="middle"><small>interrupt pending, driven by the platform</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x100</code></small></td><td align="center" valign="middle"><small><code>sstatus</code></small></td><td align="center" valign="middle"><small>supervisor status, a masked view of mstatus</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x104</code></small></td><td align="center" valign="middle"><small><code>sie</code></small></td><td align="center" valign="middle"><small>supervisor interrupt enable, a masked view of mie</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x144</code></small></td><td align="center" valign="middle"><small><code>sip</code></small></td><td align="center" valign="middle"><small>supervisor interrupt pending, a masked view of mip</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x180</code></small></td><td align="center" valign="middle"><small><code>satp</code></small></td><td align="center" valign="middle"><small>supervisor address translation and protection</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x105</code></small></td><td align="center" valign="middle"><small><code>stvec</code></small></td><td align="center" valign="middle"><small>supervisor trap vector base and mode</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x140</code></small></td><td align="center" valign="middle"><small><code>sscratch</code></small></td><td align="center" valign="middle"><small>scratch register for the supervisor trap handler</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x141</code></small></td><td align="center" valign="middle"><small><code>sepc</code></small></td><td align="center" valign="middle"><small>supervisor exception program counter</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x142</code></small></td><td align="center" valign="middle"><small><code>scause</code></small></td><td align="center" valign="middle"><small>supervisor trap cause</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0x143</code></small></td><td align="center" valign="middle"><small><code>stval</code></small></td><td align="center" valign="middle"><small>supervisor bad address or instruction</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0xB00</code></small></td><td align="center" valign="middle"><small><code>mcycle</code></small></td><td align="center" valign="middle"><small>cycle counter, low word, read only in this implementation</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0xB02</code></small></td><td align="center" valign="middle"><small><code>minstret</code></small></td><td align="center" valign="middle"><small>retired instruction counter, low word, read only in this implementation</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0xF11</code></small></td><td align="center" valign="middle"><small><code>mvendorid</code></small></td><td align="center" valign="middle"><small>vendor, zero means not implemented</small></td></tr>
<tr><td align="center" valign="middle"><small><code>0xF12</code></small></td><td align="center" valign="middle"><small><code>marchid</code></small></td><td align="center" valign="middle"><small>architecture id</small></td></tr>
</table>
</div>

</details>

<hr>

<h3>Usage</h3>

```console
$ ran lint rvcore
$ ran test rvcore
$ ran export rvcore -f rdl
```

<hr>

<h3>License</h3>

Licensed under [MIT](LICENSE-MIT), [Apache-2.0](LICENSE-APACHE), or [MulanPSL-2.0](LICENSE-MULAN).
