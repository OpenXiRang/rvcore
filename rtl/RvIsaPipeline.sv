// Generator : SpinalHDL v1.15.1    git head : 29acb00d94a438b959655fc7db981ac734c2d27c
// Component : RvIsaPipeline
// Git hash  : 307b5c1b245c22b0293f8580ac4ad8b07d495f20

`timescale 1ns/1ps

module RvIsaPipeline (
  input  wire [63:0]   io_resetVec,
  input  wire          io_runEn,
  output wire [63:0]   io_imemAddr,
  input  wire [31:0]   io_imemRdata,
  output wire          io_dmemValid,
  output wire          io_dmemWrite,
  output wire [63:0]   io_dmemAddr,
  output wire [63:0]   io_dmemWdata,
  output wire [7:0]    io_dmemWstrb,
  input  wire [63:0]   io_dmemRdata,
  output wire          io_halted,
  output wire          io_rvfiValid,
  output wire [63:0]   io_rvfiPc,
  output wire [31:0]   io_rvfiInsn,
  output wire [4:0]    io_rvfiRd,
  output wire [63:0]   io_rvfiWdata,
  output wire          io_rvfiTrap,
  output wire [1:0]    io_rvfiPriv,
  output wire          io_roccValid,
  output wire [2:0]    io_roccSlot,
  output wire [63:0]   io_roccRs1,
  output wire [63:0]   io_roccRs2,
  input  wire          clk,
  input  wire          resetn
);

  reg        [63:0]   _zz_rs1V;
  reg        [63:0]   _zz_rs2V;
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz_immI;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [11:0]   _zz_immI_1;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz_immS;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [11:0]   _zz_immS_1;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz_immB;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [12:0]   _zz_immB_1;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz_immU;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz_immU_1;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz_immJ;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [20:0]   _zz_immJ_1;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz_wbData_14;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz_wbData_15;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz_wbData_16;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz_nextPc;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [7:0]    _zz__zz_wbData_1;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_2;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [15:0]   _zz__zz_wbData_3;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_4;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz__zz_wbData_5;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_6;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [7:0]    _zz__zz_wbData_7;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_8;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [15:0]   _zz__zz_wbData_9;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_10;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz__zz_wbData_11;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_2_1;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_2_2;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_2_3;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [0:0]    _zz__zz_wbData_2_4;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_2_5;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_2_6;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [0:0]    _zz__zz_wbData_2_7;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_2_8;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_2_9;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz__zz_wbData_5_1;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz__zz_wbData_5_2;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz__zz_wbData_5_3;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz_wbData_17;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz_wbData_18;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_6_1;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [127:0]  _zz__zz_wbData_6_2;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_6_3;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_6_4;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_6_5;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_6_6;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_6_7;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [127:0]  _zz__zz_wbData_6_8;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz_wbData_19;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz_wbData_20;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_8_1;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_8_2;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_8_3;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_8_4;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [0:0]    _zz__zz_wbData_8_5;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_8_6;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [0:0]    _zz__zz_wbData_8_7;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_8_8;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_8_9;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_11_1;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz__zz_wbData_12;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz__zz_wbData_12_1;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz__zz_wbData_12_2;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz__zz_wbData_12_3;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz__zz_wbData_12_4;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz_wbData_21;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz_wbData_22;
/* verilator lint_on UNUSEDSIGNAL */
  reg        [63:0]   _zz_dWr;
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_dWdat;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [0:0]    _zz_priv;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_13;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_wbData_13_1;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [0:0]    _zz__zz_wbData_13_2;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz__zz_mtvec;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [4:0]    _zz__zz_mtvec_1;
/* verilator lint_on UNUSEDSIGNAL */
  reg        [63:0]   pc;
  reg        [63:0]   regs_0;
  reg        [63:0]   regs_1;
  reg        [63:0]   regs_2;
  reg        [63:0]   regs_3;
  reg        [63:0]   regs_4;
  reg        [63:0]   regs_5;
  reg        [63:0]   regs_6;
  reg        [63:0]   regs_7;
  reg        [63:0]   regs_8;
  reg        [63:0]   regs_9;
  reg        [63:0]   regs_10;
  reg        [63:0]   regs_11;
  reg        [63:0]   regs_12;
  reg        [63:0]   regs_13;
  reg        [63:0]   regs_14;
  reg        [63:0]   regs_15;
  reg        [63:0]   regs_16;
  reg        [63:0]   regs_17;
  reg        [63:0]   regs_18;
  reg        [63:0]   regs_19;
  reg        [63:0]   regs_20;
  reg        [63:0]   regs_21;
  reg        [63:0]   regs_22;
  reg        [63:0]   regs_23;
  reg        [63:0]   regs_24;
  reg        [63:0]   regs_25;
  reg        [63:0]   regs_26;
  reg        [63:0]   regs_27;
  reg        [63:0]   regs_28;
  reg        [63:0]   regs_29;
  reg        [63:0]   regs_30;
  reg        [63:0]   regs_31;
  reg                 halted;
  reg                 booted;
  reg        [1:0]    priv;
  reg        [63:0]   mtvec;
  reg        [63:0]   mepc;
  reg        [63:0]   mcause;
  reg        [63:0]   mstatus;
  reg        [63:0]   mscratch;
  reg        [63:0]   medeleg;
  reg        [63:0]   stvec;
  reg        [63:0]   sepc;
  reg        [63:0]   scause;
  reg        [63:0]   satp;
  reg        [63:0]   ssp;
  reg                 elp;
  wire       [6:0]    opcode;
  wire       [4:0]    rd;
  wire       [2:0]    funct3;
  wire       [4:0]    rs1;
  wire       [4:0]    rs2;
  wire       [6:0]    funct7;
  wire       [63:0]   rs1V;
  wire       [63:0]   rs2V;
  wire       [63:0]   rs1U;
  wire       [63:0]   rs2U;
  wire       [63:0]   rs1S;
  wire       [63:0]   rs2S;
  wire       [63:0]   immI;
  wire       [63:0]   immS;
  wire       [63:0]   immB;
  wire       [63:0]   immU;
  wire       [63:0]   immJ;
  reg        [63:0]   nextPc;
  reg                 wbEn;
  reg        [63:0]   wbData;
  reg                 trapEn;
  reg        [63:0]   trapCse;
  reg                 dVal;
  reg                 dWr;
  reg        [63:0]   dAddr;
  reg        [63:0]   dWdat;
  reg        [7:0]    dStrb;
  reg                 doHalt;
  reg                 roccV;
  reg        [2:0]    roccSlt;
  wire                active;
  wire                when_RvIsaPipeline_l101;
  wire                when_RvIsaPipeline_l110;
  wire                when_RvIsaPipeline_l116;
  reg                 when_RvIsaPipeline_l125;
  reg        [63:0]   _zz_wbData;
  reg        [7:0]    _zz_dStrb;
/* verilator lint_off UNUSEDSIGNAL */
  wire       [5:0]    _zz_wbData_1;
/* verilator lint_on UNUSEDSIGNAL */
  reg        [63:0]   _zz_wbData_2;
/* verilator lint_off UNUSEDSIGNAL */
  wire       [4:0]    _zz_wbData_3;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz_wbData_4;
/* verilator lint_on UNUSEDSIGNAL */
  reg        [31:0]   _zz_wbData_5;
  wire                when_RvIsaPipeline_l177;
  reg        [63:0]   _zz_wbData_6;
/* verilator lint_off UNUSEDSIGNAL */
  wire       [5:0]    _zz_wbData_7;
/* verilator lint_on UNUSEDSIGNAL */
  reg        [63:0]   _zz_wbData_8;
  wire                when_RvIsaPipeline_l186;
  wire                when_RvIsaPipeline_l188;
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz_wbData_9;
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz_wbData_10;
/* verilator lint_on UNUSEDSIGNAL */
  reg        [31:0]   _zz_wbData_11;
  wire                when_RvIsaPipeline_l207;
  reg        [31:0]   _zz_wbData_12;
  wire       [4:0]    switch_Misc_l245;
  wire                when_RvIsaPipeline_l223;
/* verilator lint_off UNUSEDSIGNAL */
  wire       [31:0]   _zz_1;
/* verilator lint_on UNUSEDSIGNAL */
  reg        [63:0]   _zz_dWdat;
  wire       [11:0]   switch_Misc_l245_1;
  wire                when_RvIsaPipeline_l241;
  wire                when_RvIsaPipeline_l242;
  wire                when_RvIsaPipeline_l251;
  wire                when_RvIsaPipeline_l244;
  wire                when_RvIsaPipeline_l246;
  wire                when_RvIsaPipeline_l248;
  wire                when_RvIsaPipeline_l250;
  reg        [63:0]   _zz_wbData_13;
/* verilator lint_off UNUSEDSIGNAL */
  wire       [63:0]   _zz_mtvec;
/* verilator lint_on UNUSEDSIGNAL */
  wire       [1:0]    switch_Misc_l245_2;
  reg        [63:0]   _zz_mtvec_1;
  wire                when_RvIsaPipeline_l283;
  wire                when_RvIsaPipeline_l289;

  assign _zz_immI_1 = io_imemRdata[31 : 20];
  assign _zz_immI = {{52{_zz_immI_1[11]}}, _zz_immI_1};
  assign _zz_immS_1 = {io_imemRdata[31 : 25],io_imemRdata[11 : 7]};
  assign _zz_immS = {{52{_zz_immS_1[11]}}, _zz_immS_1};
  assign _zz_immB_1 = {io_imemRdata[31],io_imemRdata[7],io_imemRdata[30 : 25],io_imemRdata[11 : 8],1'b0};
  assign _zz_immB = {{51{_zz_immB_1[12]}}, _zz_immB_1};
  assign _zz_immU_1 = {io_imemRdata[31 : 12],12'h0};
  assign _zz_immU = {{32{_zz_immU_1[31]}}, _zz_immU_1};
  assign _zz_immJ_1 = {io_imemRdata[31],io_imemRdata[19 : 12],io_imemRdata[20],io_imemRdata[30 : 21],1'b0};
  assign _zz_immJ = {{43{_zz_immJ_1[20]}}, _zz_immJ_1};
  assign _zz_wbData_14 = (pc + immU);
  assign _zz_wbData_15 = (pc + 64'h0000000000000004);
  assign _zz_wbData_16 = (pc + 64'h0000000000000004);
  assign _zz_nextPc = (rs1U + immI);
  assign _zz__zz_wbData_1 = io_dmemRdata[7 : 0];
  assign _zz__zz_wbData = {{56{_zz__zz_wbData_1[7]}}, _zz__zz_wbData_1};
  assign _zz__zz_wbData_3 = io_dmemRdata[15 : 0];
  assign _zz__zz_wbData_2 = {{48{_zz__zz_wbData_3[15]}}, _zz__zz_wbData_3};
  assign _zz__zz_wbData_5 = io_dmemRdata[31 : 0];
  assign _zz__zz_wbData_4 = {{32{_zz__zz_wbData_5[31]}}, _zz__zz_wbData_5};
  assign _zz__zz_wbData_7 = io_dmemRdata[7 : 0];
  assign _zz__zz_wbData_6 = {56'd0, _zz__zz_wbData_7};
  assign _zz__zz_wbData_9 = io_dmemRdata[15 : 0];
  assign _zz__zz_wbData_8 = {48'd0, _zz__zz_wbData_9};
  assign _zz__zz_wbData_11 = io_dmemRdata[31 : 0];
  assign _zz__zz_wbData_10 = {32'd0, _zz__zz_wbData_11};
  assign _zz__zz_wbData_2_1 = (rs1U + immI);
  assign _zz__zz_wbData_2_2 = (rs1U <<< _zz_wbData_1);
  assign _zz__zz_wbData_2_4 = ($signed(rs1S) < $signed(_zz__zz_wbData_2_5));
  assign _zz__zz_wbData_2_3 = {63'd0, _zz__zz_wbData_2_4};
  assign _zz__zz_wbData_2_5 = immI;
  assign _zz__zz_wbData_2_7 = (rs1U < immI);
  assign _zz__zz_wbData_2_6 = {63'd0, _zz__zz_wbData_2_7};
  assign _zz__zz_wbData_2_8 = ($signed(rs1S) >>> _zz_wbData_1);
  assign _zz__zz_wbData_2_9 = (rs1U >>> _zz_wbData_1);
  assign _zz__zz_wbData_5_1 = ($signed(_zz__zz_wbData_5_2) >>> _zz_wbData_3);
  assign _zz__zz_wbData_5_2 = _zz_wbData_4;
  assign _zz__zz_wbData_5_3 = (_zz_wbData_4 >>> _zz_wbData_3);
  assign _zz_wbData_18 = _zz_wbData_5;
  assign _zz_wbData_17 = {{32{_zz_wbData_18[31]}}, _zz_wbData_18};
  assign _zz__zz_wbData_6_2 = ($signed(rs1S) * $signed(rs2S));
  assign _zz__zz_wbData_6_1 = _zz__zz_wbData_6_2[63:0];
  assign _zz__zz_wbData_6_3 = ($signed(rs1S) / $signed(rs2S));
  assign _zz__zz_wbData_6_4 = (rs1U / rs2U);
  assign _zz__zz_wbData_6_5 = ($signed(rs1S) % $signed(rs2S));
  assign _zz__zz_wbData_6_6 = (rs1U % rs2U);
  assign _zz__zz_wbData_6_8 = (rs1U * rs2U);
  assign _zz__zz_wbData_6_7 = _zz__zz_wbData_6_8[63:0];
  assign _zz_wbData_19 = (_zz_wbData_20 + rs2U);
  assign _zz_wbData_20 = (rs1U <<< 1);
  assign _zz__zz_wbData_8_1 = (rs1U - rs2U);
  assign _zz__zz_wbData_8_2 = (rs1U + rs2U);
  assign _zz__zz_wbData_8_3 = (rs1U <<< _zz_wbData_7);
  assign _zz__zz_wbData_8_5 = ($signed(rs1S) < $signed(rs2S));
  assign _zz__zz_wbData_8_4 = {63'd0, _zz__zz_wbData_8_5};
  assign _zz__zz_wbData_8_7 = (rs1U < rs2U);
  assign _zz__zz_wbData_8_6 = {63'd0, _zz__zz_wbData_8_7};
  assign _zz__zz_wbData_8_8 = ($signed(rs1S) >>> _zz_wbData_7);
  assign _zz__zz_wbData_8_9 = (rs1U >>> _zz_wbData_7);
  assign _zz__zz_wbData_11_1 = (_zz_wbData_9 * _zz_wbData_10);
  assign _zz__zz_wbData_12 = (_zz_wbData_9 - _zz_wbData_10);
  assign _zz__zz_wbData_12_1 = (_zz_wbData_9 + _zz_wbData_10);
  assign _zz__zz_wbData_12_2 = ($signed(_zz__zz_wbData_12_3) >>> _zz_wbData_10[4 : 0]);
  assign _zz__zz_wbData_12_3 = _zz_wbData_9;
  assign _zz__zz_wbData_12_4 = (_zz_wbData_9 >>> _zz_wbData_10[4 : 0]);
  assign _zz_wbData_22 = _zz_wbData_11;
  assign _zz_wbData_21 = {{32{_zz_wbData_22[31]}}, _zz_wbData_22};
  assign _zz__zz_dWdat = (io_dmemRdata + rs2U);
  assign _zz_priv = mstatus[8];
  assign _zz__zz_wbData_13 = (_zz__zz_wbData_13_1 <<< 23);
  assign _zz__zz_wbData_13_2 = elp;
  assign _zz__zz_wbData_13_1 = {63'd0, _zz__zz_wbData_13_2};
  assign _zz__zz_mtvec_1 = io_imemRdata[19 : 15];
  assign _zz__zz_mtvec = {59'd0, _zz__zz_mtvec_1};
  always @(*) begin
    case(rs1)
      5'b00000 : _zz_rs1V = regs_0;
      5'b00001 : _zz_rs1V = regs_1;
      5'b00010 : _zz_rs1V = regs_2;
      5'b00011 : _zz_rs1V = regs_3;
      5'b00100 : _zz_rs1V = regs_4;
      5'b00101 : _zz_rs1V = regs_5;
      5'b00110 : _zz_rs1V = regs_6;
      5'b00111 : _zz_rs1V = regs_7;
      5'b01000 : _zz_rs1V = regs_8;
      5'b01001 : _zz_rs1V = regs_9;
      5'b01010 : _zz_rs1V = regs_10;
      5'b01011 : _zz_rs1V = regs_11;
      5'b01100 : _zz_rs1V = regs_12;
      5'b01101 : _zz_rs1V = regs_13;
      5'b01110 : _zz_rs1V = regs_14;
      5'b01111 : _zz_rs1V = regs_15;
      5'b10000 : _zz_rs1V = regs_16;
      5'b10001 : _zz_rs1V = regs_17;
      5'b10010 : _zz_rs1V = regs_18;
      5'b10011 : _zz_rs1V = regs_19;
      5'b10100 : _zz_rs1V = regs_20;
      5'b10101 : _zz_rs1V = regs_21;
      5'b10110 : _zz_rs1V = regs_22;
      5'b10111 : _zz_rs1V = regs_23;
      5'b11000 : _zz_rs1V = regs_24;
      5'b11001 : _zz_rs1V = regs_25;
      5'b11010 : _zz_rs1V = regs_26;
      5'b11011 : _zz_rs1V = regs_27;
      5'b11100 : _zz_rs1V = regs_28;
      5'b11101 : _zz_rs1V = regs_29;
      5'b11110 : _zz_rs1V = regs_30;
      default : _zz_rs1V = regs_31;
    endcase
  end

  always @(*) begin
    case(rs2)
      5'b00000 : _zz_rs2V = regs_0;
      5'b00001 : _zz_rs2V = regs_1;
      5'b00010 : _zz_rs2V = regs_2;
      5'b00011 : _zz_rs2V = regs_3;
      5'b00100 : _zz_rs2V = regs_4;
      5'b00101 : _zz_rs2V = regs_5;
      5'b00110 : _zz_rs2V = regs_6;
      5'b00111 : _zz_rs2V = regs_7;
      5'b01000 : _zz_rs2V = regs_8;
      5'b01001 : _zz_rs2V = regs_9;
      5'b01010 : _zz_rs2V = regs_10;
      5'b01011 : _zz_rs2V = regs_11;
      5'b01100 : _zz_rs2V = regs_12;
      5'b01101 : _zz_rs2V = regs_13;
      5'b01110 : _zz_rs2V = regs_14;
      5'b01111 : _zz_rs2V = regs_15;
      5'b10000 : _zz_rs2V = regs_16;
      5'b10001 : _zz_rs2V = regs_17;
      5'b10010 : _zz_rs2V = regs_18;
      5'b10011 : _zz_rs2V = regs_19;
      5'b10100 : _zz_rs2V = regs_20;
      5'b10101 : _zz_rs2V = regs_21;
      5'b10110 : _zz_rs2V = regs_22;
      5'b10111 : _zz_rs2V = regs_23;
      5'b11000 : _zz_rs2V = regs_24;
      5'b11001 : _zz_rs2V = regs_25;
      5'b11010 : _zz_rs2V = regs_26;
      5'b11011 : _zz_rs2V = regs_27;
      5'b11100 : _zz_rs2V = regs_28;
      5'b11101 : _zz_rs2V = regs_29;
      5'b11110 : _zz_rs2V = regs_30;
      default : _zz_rs2V = regs_31;
    endcase
  end

  always @(*) begin
    case(rd)
      5'b00000 : _zz_dWr = regs_0;
      5'b00001 : _zz_dWr = regs_1;
      5'b00010 : _zz_dWr = regs_2;
      5'b00011 : _zz_dWr = regs_3;
      5'b00100 : _zz_dWr = regs_4;
      5'b00101 : _zz_dWr = regs_5;
      5'b00110 : _zz_dWr = regs_6;
      5'b00111 : _zz_dWr = regs_7;
      5'b01000 : _zz_dWr = regs_8;
      5'b01001 : _zz_dWr = regs_9;
      5'b01010 : _zz_dWr = regs_10;
      5'b01011 : _zz_dWr = regs_11;
      5'b01100 : _zz_dWr = regs_12;
      5'b01101 : _zz_dWr = regs_13;
      5'b01110 : _zz_dWr = regs_14;
      5'b01111 : _zz_dWr = regs_15;
      5'b10000 : _zz_dWr = regs_16;
      5'b10001 : _zz_dWr = regs_17;
      5'b10010 : _zz_dWr = regs_18;
      5'b10011 : _zz_dWr = regs_19;
      5'b10100 : _zz_dWr = regs_20;
      5'b10101 : _zz_dWr = regs_21;
      5'b10110 : _zz_dWr = regs_22;
      5'b10111 : _zz_dWr = regs_23;
      5'b11000 : _zz_dWr = regs_24;
      5'b11001 : _zz_dWr = regs_25;
      5'b11010 : _zz_dWr = regs_26;
      5'b11011 : _zz_dWr = regs_27;
      5'b11100 : _zz_dWr = regs_28;
      5'b11101 : _zz_dWr = regs_29;
      5'b11110 : _zz_dWr = regs_30;
      default : _zz_dWr = regs_31;
    endcase
  end

  assign opcode = io_imemRdata[6 : 0];
  assign rd = io_imemRdata[11 : 7];
  assign funct3 = io_imemRdata[14 : 12];
  assign rs1 = io_imemRdata[19 : 15];
  assign rs2 = io_imemRdata[24 : 20];
  assign funct7 = io_imemRdata[31 : 25];
  assign rs1V = ((rs1 == 5'h0) ? 64'h0 : _zz_rs1V);
  assign rs2V = ((rs2 == 5'h0) ? 64'h0 : _zz_rs2V);
  assign rs1U = rs1V;
  assign rs2U = rs2V;
  assign rs1S = rs1V;
  assign rs2S = rs2V;
  assign immI = _zz_immI;
  assign immS = _zz_immS;
  assign immB = _zz_immB;
  assign immU = _zz_immU;
  assign immJ = _zz_immJ;
  always @(*) begin
    nextPc = (pc + 64'h0000000000000004);
    case(opcode)
      7'h6f : begin
        nextPc = (pc + immJ);
      end
      7'h67 : begin
        nextPc = (_zz_nextPc & (~ 64'h0000000000000001));
      end
      7'h63 : begin
        if(when_RvIsaPipeline_l125) begin
          nextPc = (pc + immB);
        end
      end
      7'h73 : begin
        if(when_RvIsaPipeline_l241) begin
          if(!when_RvIsaPipeline_l242) begin
            if(!when_RvIsaPipeline_l244) begin
              if(when_RvIsaPipeline_l246) begin
                nextPc = mepc;
              end else begin
                if(when_RvIsaPipeline_l248) begin
                  nextPc = sepc;
                end
              end
            end
          end
        end
      end
      default : begin
      end
    endcase
  end

  always @(*) begin
    wbEn = 1'b0;
    case(opcode)
      7'h37 : begin
        wbEn = 1'b1;
      end
      7'h17 : begin
        wbEn = 1'b1;
      end
      7'h6f : begin
        wbEn = 1'b1;
      end
      7'h67 : begin
        wbEn = 1'b1;
      end
      7'h03 : begin
        wbEn = 1'b1;
      end
      7'h13 : begin
        wbEn = 1'b1;
      end
      7'h1b : begin
        wbEn = 1'b1;
      end
      7'h33 : begin
        wbEn = 1'b1;
      end
      7'h3b : begin
        wbEn = 1'b1;
      end
      7'h2f : begin
        wbEn = 1'b1;
      end
      7'h73 : begin
        if(!when_RvIsaPipeline_l241) begin
          wbEn = 1'b1;
        end
      end
      default : begin
      end
    endcase
  end

  always @(*) begin
    wbData = 64'h0;
    case(opcode)
      7'h37 : begin
        wbData = immU;
      end
      7'h17 : begin
        wbData = _zz_wbData_14;
      end
      7'h6f : begin
        wbData = _zz_wbData_15;
      end
      7'h67 : begin
        wbData = _zz_wbData_16;
      end
      7'h03 : begin
        wbData = _zz_wbData;
      end
      7'h13 : begin
        wbData = _zz_wbData_2;
      end
      7'h1b : begin
        wbData = _zz_wbData_17;
      end
      7'h33 : begin
        if(when_RvIsaPipeline_l177) begin
          wbData = _zz_wbData_6;
        end else begin
          if(when_RvIsaPipeline_l186) begin
            wbData = _zz_wbData_19;
          end else begin
            if(when_RvIsaPipeline_l188) begin
              wbData = ((funct3 == 3'b101) ? ((rs2U == 64'h0) ? 64'h0 : rs1V) : ((rs2U != 64'h0) ? 64'h0 : rs1V));
            end else begin
              wbData = _zz_wbData_8;
            end
          end
        end
      end
      7'h3b : begin
        wbData = _zz_wbData_21;
      end
      7'h2f : begin
        wbData = io_dmemRdata;
      end
      7'h73 : begin
        if(!when_RvIsaPipeline_l241) begin
          wbData = _zz_wbData_13;
        end
      end
      default : begin
      end
    endcase
  end

  always @(*) begin
    trapEn = 1'b0;
    case(opcode)
      7'h73 : begin
        if(when_RvIsaPipeline_l241) begin
          if(when_RvIsaPipeline_l242) begin
            trapEn = 1'b1;
          end else begin
            if(!when_RvIsaPipeline_l244) begin
              if(!when_RvIsaPipeline_l246) begin
                if(!when_RvIsaPipeline_l248) begin
                  if(when_RvIsaPipeline_l250) begin
                    if(when_RvIsaPipeline_l251) begin
                      trapEn = 1'b1;
                    end
                  end
                end
              end
            end
          end
        end
      end
      default : begin
      end
    endcase
  end

  always @(*) begin
    trapCse = 64'h0;
    case(opcode)
      7'h73 : begin
        if(when_RvIsaPipeline_l241) begin
          if(when_RvIsaPipeline_l242) begin
            trapCse = ((priv == 2'b00) ? 64'h0000000000000008 : ((priv == 2'b01) ? 64'h0000000000000009 : 64'h000000000000000b));
          end else begin
            if(!when_RvIsaPipeline_l244) begin
              if(!when_RvIsaPipeline_l246) begin
                if(!when_RvIsaPipeline_l248) begin
                  if(when_RvIsaPipeline_l250) begin
                    if(when_RvIsaPipeline_l251) begin
                      trapCse = 64'h0000000000000012;
                    end
                  end
                end
              end
            end
          end
        end
      end
      default : begin
      end
    endcase
  end

  always @(*) begin
    dVal = 1'b0;
    case(opcode)
      7'h03 : begin
        dVal = active;
      end
      7'h23 : begin
        dVal = active;
      end
      7'h2f : begin
        dVal = active;
      end
      default : begin
      end
    endcase
  end

  always @(*) begin
    dWr = 1'b0;
    case(opcode)
      7'h23 : begin
        dWr = 1'b1;
      end
      7'h2f : begin
        if(when_RvIsaPipeline_l223) begin
          dWr = (active && (io_dmemRdata == ((rd == 5'h0) ? 64'h0 : _zz_dWr)));
        end else begin
          dWr = active;
        end
      end
      default : begin
      end
    endcase
  end

  always @(*) begin
    dAddr = 64'h0;
    case(opcode)
      7'h03 : begin
        dAddr = (rs1U + immI);
      end
      7'h23 : begin
        dAddr = (rs1U + immS);
      end
      7'h2f : begin
        dAddr = rs1U;
      end
      default : begin
      end
    endcase
  end

  always @(*) begin
    dWdat = 64'h0;
    case(opcode)
      7'h23 : begin
        dWdat = rs2V;
      end
      7'h2f : begin
        if(when_RvIsaPipeline_l223) begin
          dWdat = rs2V;
        end else begin
          dWdat = _zz_dWdat;
        end
      end
      default : begin
      end
    endcase
  end

  always @(*) begin
    dStrb = 8'h0;
    case(opcode)
      7'h23 : begin
        dStrb = _zz_dStrb;
      end
      7'h2f : begin
        dStrb = 8'hff;
      end
      default : begin
      end
    endcase
  end

  always @(*) begin
    doHalt = 1'b0;
    case(opcode)
      7'h73 : begin
        if(when_RvIsaPipeline_l241) begin
          if(!when_RvIsaPipeline_l242) begin
            if(when_RvIsaPipeline_l244) begin
              doHalt = 1'b1;
            end
          end
        end
      end
      default : begin
      end
    endcase
  end

  always @(*) begin
    roccV = 1'b0;
    case(opcode)
      7'h0b : begin
        roccV = 1'b1;
      end
      7'h2b : begin
        roccV = 1'b1;
      end
      7'h5b : begin
        roccV = 1'b1;
      end
      default : begin
      end
    endcase
  end

  always @(*) begin
    roccSlt = 3'b000;
    case(opcode)
      7'h0b : begin
        roccSlt = 3'b001;
      end
      7'h2b : begin
        roccSlt = 3'b010;
      end
      7'h5b : begin
        roccSlt = 3'b100;
      end
      default : begin
      end
    endcase
  end

  assign active = ((io_runEn && booted) && (! halted));
  assign when_RvIsaPipeline_l101 = ((! booted) && io_runEn);
  assign when_RvIsaPipeline_l110 = ((active && elp) && (rd == 5'h0));
  assign when_RvIsaPipeline_l116 = ((1'b1 && (rs1 != 5'h01)) && (rs1 != 5'h05));
  always @(*) begin
    case(funct3)
      3'b000 : begin
        when_RvIsaPipeline_l125 = (rs1U == rs2U);
      end
      3'b001 : begin
        when_RvIsaPipeline_l125 = (rs1U != rs2U);
      end
      3'b100 : begin
        when_RvIsaPipeline_l125 = ($signed(rs1S) < $signed(rs2S));
      end
      3'b101 : begin
        when_RvIsaPipeline_l125 = ($signed(rs2S) <= $signed(rs1S));
      end
      3'b110 : begin
        when_RvIsaPipeline_l125 = (rs1U < rs2U);
      end
      3'b111 : begin
        when_RvIsaPipeline_l125 = (rs2U <= rs1U);
      end
      default : begin
        when_RvIsaPipeline_l125 = 1'b0;
      end
    endcase
  end

  always @(*) begin
    case(funct3)
      3'b000 : begin
        _zz_wbData = _zz__zz_wbData;
      end
      3'b001 : begin
        _zz_wbData = _zz__zz_wbData_2;
      end
      3'b010 : begin
        _zz_wbData = _zz__zz_wbData_4;
      end
      3'b011 : begin
        _zz_wbData = io_dmemRdata;
      end
      3'b100 : begin
        _zz_wbData = _zz__zz_wbData_6;
      end
      3'b101 : begin
        _zz_wbData = _zz__zz_wbData_8;
      end
      3'b110 : begin
        _zz_wbData = _zz__zz_wbData_10;
      end
      default : begin
        _zz_wbData = io_dmemRdata;
      end
    endcase
  end

  always @(*) begin
    case(funct3)
      3'b000 : begin
        _zz_dStrb = 8'h01;
      end
      3'b001 : begin
        _zz_dStrb = 8'h03;
      end
      3'b010 : begin
        _zz_dStrb = 8'h0f;
      end
      default : begin
        _zz_dStrb = 8'hff;
      end
    endcase
  end

  assign _zz_wbData_1 = io_imemRdata[25 : 20];
  always @(*) begin
    case(funct3)
      3'b000 : begin
        _zz_wbData_2 = _zz__zz_wbData_2_1;
      end
      3'b001 : begin
        _zz_wbData_2 = _zz__zz_wbData_2_2;
      end
      3'b010 : begin
        _zz_wbData_2 = _zz__zz_wbData_2_3;
      end
      3'b011 : begin
        _zz_wbData_2 = _zz__zz_wbData_2_6;
      end
      3'b100 : begin
        _zz_wbData_2 = (rs1V ^ immI);
      end
      3'b101 : begin
        _zz_wbData_2 = (io_imemRdata[30] ? _zz__zz_wbData_2_8 : _zz__zz_wbData_2_9);
      end
      3'b110 : begin
        _zz_wbData_2 = (rs1V | immI);
      end
      default : begin
        _zz_wbData_2 = (rs1V & immI);
      end
    endcase
  end

  assign _zz_wbData_3 = io_imemRdata[24 : 20];
  assign _zz_wbData_4 = rs1U[31 : 0];
  always @(*) begin
    case(funct3)
      3'b000 : begin
        _zz_wbData_5 = (_zz_wbData_4 + immI[31 : 0]);
      end
      3'b001 : begin
        _zz_wbData_5 = (_zz_wbData_4 <<< _zz_wbData_3);
      end
      3'b101 : begin
        _zz_wbData_5 = (io_imemRdata[30] ? _zz__zz_wbData_5_1 : _zz__zz_wbData_5_3);
      end
      default : begin
        _zz_wbData_5 = _zz_wbData_4;
      end
    endcase
  end

  assign when_RvIsaPipeline_l177 = ((funct7 == 7'h01) && 1'b1);
  always @(*) begin
    case(funct3)
      3'b000 : begin
        _zz_wbData_6 = _zz__zz_wbData_6_1;
      end
      3'b100 : begin
        _zz_wbData_6 = (($signed(rs2S) == $signed(64'h0)) ? 64'hffffffffffffffff : _zz__zz_wbData_6_3);
      end
      3'b101 : begin
        _zz_wbData_6 = ((rs2U == 64'h0) ? 64'hffffffffffffffff : _zz__zz_wbData_6_4);
      end
      3'b110 : begin
        _zz_wbData_6 = (($signed(rs2S) == $signed(64'h0)) ? rs1V : _zz__zz_wbData_6_5);
      end
      3'b111 : begin
        _zz_wbData_6 = ((rs2U == 64'h0) ? rs1V : _zz__zz_wbData_6_6);
      end
      default : begin
        _zz_wbData_6 = _zz__zz_wbData_6_7;
      end
    endcase
  end

  assign _zz_wbData_7 = rs2U[5 : 0];
  always @(*) begin
    case(funct3)
      3'b000 : begin
        _zz_wbData_8 = (io_imemRdata[30] ? _zz__zz_wbData_8_1 : _zz__zz_wbData_8_2);
      end
      3'b001 : begin
        _zz_wbData_8 = _zz__zz_wbData_8_3;
      end
      3'b010 : begin
        _zz_wbData_8 = _zz__zz_wbData_8_4;
      end
      3'b011 : begin
        _zz_wbData_8 = _zz__zz_wbData_8_6;
      end
      3'b100 : begin
        _zz_wbData_8 = (rs1V ^ rs2V);
      end
      3'b101 : begin
        _zz_wbData_8 = (io_imemRdata[30] ? _zz__zz_wbData_8_8 : _zz__zz_wbData_8_9);
      end
      3'b110 : begin
        _zz_wbData_8 = (rs1V | rs2V);
      end
      default : begin
        _zz_wbData_8 = (rs1V & rs2V);
      end
    endcase
  end

  assign when_RvIsaPipeline_l186 = (((funct7 == 7'h10) && 1'b1) && (funct3 == 3'b010));
  assign when_RvIsaPipeline_l188 = ((funct7 == 7'h07) && 1'b1);
  assign _zz_wbData_9 = rs1U[31 : 0];
  assign _zz_wbData_10 = rs2U[31 : 0];
  assign when_RvIsaPipeline_l207 = ((funct7 == 7'h01) && 1'b1);
  always @(*) begin
    if(when_RvIsaPipeline_l207) begin
      _zz_wbData_11 = _zz__zz_wbData_11_1[31 : 0];
    end else begin
      _zz_wbData_11 = _zz_wbData_12;
    end
  end

  always @(*) begin
    case(funct3)
      3'b000 : begin
        _zz_wbData_12 = (io_imemRdata[30] ? _zz__zz_wbData_12 : _zz__zz_wbData_12_1);
      end
      3'b001 : begin
        _zz_wbData_12 = (_zz_wbData_9 <<< _zz_wbData_10[4 : 0]);
      end
      3'b101 : begin
        _zz_wbData_12 = (io_imemRdata[30] ? _zz__zz_wbData_12_2 : _zz__zz_wbData_12_4);
      end
      default : begin
        _zz_wbData_12 = (_zz_wbData_9 + _zz_wbData_10);
      end
    endcase
  end

  assign switch_Misc_l245 = io_imemRdata[31 : 27];
  assign when_RvIsaPipeline_l223 = ((switch_Misc_l245 == 5'h05) && 1'b1);
  assign _zz_1 = ({31'd0,1'b1} <<< rd);
  always @(*) begin
    case(switch_Misc_l245)
      5'h0 : begin
        _zz_dWdat = _zz__zz_dWdat;
      end
      5'h01 : begin
        _zz_dWdat = rs2V;
      end
      5'h04 : begin
        _zz_dWdat = (io_dmemRdata ^ rs2V);
      end
      5'h08 : begin
        _zz_dWdat = (io_dmemRdata | rs2V);
      end
      5'h0c : begin
        _zz_dWdat = (io_dmemRdata & rs2V);
      end
      default : begin
        _zz_dWdat = rs2V;
      end
    endcase
  end

  assign switch_Misc_l245_1 = io_imemRdata[31 : 20];
  assign when_RvIsaPipeline_l241 = (funct3 == 3'b000);
  assign when_RvIsaPipeline_l242 = (io_imemRdata[31 : 20] == 12'h0);
  assign when_RvIsaPipeline_l251 = (io_dmemRdata != rs1V);
  assign when_RvIsaPipeline_l244 = (io_imemRdata[31 : 20] == 12'h001);
  assign when_RvIsaPipeline_l246 = (io_imemRdata[31 : 20] == 12'h302);
  assign when_RvIsaPipeline_l248 = (io_imemRdata[31 : 20] == 12'h102);
  assign when_RvIsaPipeline_l250 = ((io_imemRdata[31 : 20] == 12'hce1) && 1'b1);
  always @(*) begin
    case(switch_Misc_l245_1)
      12'h105 : begin
        _zz_wbData_13 = stvec;
      end
      12'h141 : begin
        _zz_wbData_13 = sepc;
      end
      12'h142 : begin
        _zz_wbData_13 = scause;
      end
      12'h180 : begin
        _zz_wbData_13 = satp;
      end
      12'h300 : begin
        _zz_wbData_13 = (mstatus | _zz__zz_wbData_13);
      end
      12'h302 : begin
        _zz_wbData_13 = medeleg;
      end
      12'h305 : begin
        _zz_wbData_13 = mtvec;
      end
      12'h340 : begin
        _zz_wbData_13 = mscratch;
      end
      12'h341 : begin
        _zz_wbData_13 = mepc;
      end
      12'h342 : begin
        _zz_wbData_13 = mcause;
      end
      12'h011 : begin
        _zz_wbData_13 = ssp;
      end
      default : begin
        _zz_wbData_13 = 64'h0;
      end
    endcase
  end

  assign _zz_mtvec = (funct3[2] ? _zz__zz_mtvec : rs1V);
  assign switch_Misc_l245_2 = funct3[1 : 0];
  always @(*) begin
    case(switch_Misc_l245_2)
      2'b01 : begin
        _zz_mtvec_1 = _zz_mtvec;
      end
      2'b10 : begin
        _zz_mtvec_1 = (_zz_wbData_13 | _zz_mtvec);
      end
      2'b11 : begin
        _zz_mtvec_1 = (_zz_wbData_13 & (~ _zz_mtvec));
      end
      default : begin
        _zz_mtvec_1 = _zz_wbData_13;
      end
    endcase
  end

  assign when_RvIsaPipeline_l283 = ((priv <= 2'b01) && medeleg[trapCse[5 : 0]]);
  assign when_RvIsaPipeline_l289 = (wbEn && (rd != 5'h0));
  assign io_imemAddr = pc;
  assign io_dmemValid = dVal;
  assign io_dmemWrite = dWr;
  assign io_dmemAddr = dAddr;
  assign io_dmemWdata = dWdat;
  assign io_dmemWstrb = dStrb;
  assign io_halted = halted;
  assign io_rvfiValid = (active && (! doHalt));
  assign io_rvfiPc = pc;
  assign io_rvfiInsn = io_imemRdata;
  assign io_rvfiRd = ((wbEn && (! trapEn)) ? rd : 5'h0);
  assign io_rvfiWdata = (((wbEn && (! trapEn)) && (rd != 5'h0)) ? wbData : 64'h0);
  assign io_rvfiTrap = trapEn;
  assign io_rvfiPriv = priv;
  assign io_roccValid = (active && roccV);
  assign io_roccSlot = roccSlt;
  assign io_roccRs1 = rs1V;
  assign io_roccRs2 = rs2V;
  always @(posedge clk) begin
    if(!resetn) begin
      pc <= 64'h0000000080000000;
      regs_0 <= 64'h0;
      regs_1 <= 64'h0;
      regs_2 <= 64'h0;
      regs_3 <= 64'h0;
      regs_4 <= 64'h0;
      regs_5 <= 64'h0;
      regs_6 <= 64'h0;
      regs_7 <= 64'h0;
      regs_8 <= 64'h0;
      regs_9 <= 64'h0;
      regs_10 <= 64'h0;
      regs_11 <= 64'h0;
      regs_12 <= 64'h0;
      regs_13 <= 64'h0;
      regs_14 <= 64'h0;
      regs_15 <= 64'h0;
      regs_16 <= 64'h0;
      regs_17 <= 64'h0;
      regs_18 <= 64'h0;
      regs_19 <= 64'h0;
      regs_20 <= 64'h0;
      regs_21 <= 64'h0;
      regs_22 <= 64'h0;
      regs_23 <= 64'h0;
      regs_24 <= 64'h0;
      regs_25 <= 64'h0;
      regs_26 <= 64'h0;
      regs_27 <= 64'h0;
      regs_28 <= 64'h0;
      regs_29 <= 64'h0;
      regs_30 <= 64'h0;
      regs_31 <= 64'h0;
      halted <= 1'b0;
      booted <= 1'b0;
      priv <= 2'b11;
      mtvec <= 64'h0;
      mepc <= 64'h0;
      mcause <= 64'h0;
      mstatus <= 64'h0;
      mscratch <= 64'h0;
      medeleg <= 64'h0;
      stvec <= 64'h0;
      sepc <= 64'h0;
      scause <= 64'h0;
      satp <= 64'h0;
      ssp <= 64'h000000008000f000;
      elp <= 1'b0;
    end else begin
      if(when_RvIsaPipeline_l101) begin
        pc <= io_resetVec;
        booted <= 1'b1;
      end
      case(opcode)
        7'h17 : begin
          if(when_RvIsaPipeline_l110) begin
            elp <= 1'b0;
          end
        end
        7'h67 : begin
          if(when_RvIsaPipeline_l116) begin
            elp <= 1'b1;
          end
        end
        7'h73 : begin
          if(when_RvIsaPipeline_l241) begin
            if(!when_RvIsaPipeline_l242) begin
              if(!when_RvIsaPipeline_l244) begin
                if(when_RvIsaPipeline_l246) begin
                  priv <= mstatus[12 : 11];
                end else begin
                  if(when_RvIsaPipeline_l248) begin
                    priv <= {1'd0, _zz_priv};
                  end else begin
                    if(when_RvIsaPipeline_l250) begin
                      if(active) begin
                        ssp <= (ssp + 64'h0000000000000008);
                      end
                    end
                  end
                end
              end
            end
          end else begin
            if(active) begin
              case(switch_Misc_l245_1)
                12'h105 : begin
                  stvec <= _zz_mtvec_1;
                end
                12'h141 : begin
                  sepc <= _zz_mtvec_1;
                end
                12'h142 : begin
                  scause <= _zz_mtvec_1;
                end
                12'h180 : begin
                  satp <= _zz_mtvec_1;
                end
                12'h300 : begin
                  mstatus <= _zz_mtvec_1;
                end
                12'h302 : begin
                  medeleg <= _zz_mtvec_1;
                end
                12'h305 : begin
                  mtvec <= _zz_mtvec_1;
                end
                12'h340 : begin
                  mscratch <= _zz_mtvec_1;
                end
                12'h341 : begin
                  mepc <= _zz_mtvec_1;
                end
                12'h342 : begin
                  mcause <= _zz_mtvec_1;
                end
                default : begin
                end
              endcase
            end
          end
        end
        default : begin
        end
      endcase
      if(active) begin
        if(trapEn) begin
          if(when_RvIsaPipeline_l283) begin
            sepc <= pc;
            scause <= trapCse;
            pc <= stvec;
            priv <= 2'b01;
          end else begin
            mepc <= pc;
            mcause <= trapCse;
            pc <= mtvec;
            priv <= 2'b11;
          end
        end else begin
          if(doHalt) begin
            halted <= 1'b1;
          end else begin
            pc <= nextPc;
            if(when_RvIsaPipeline_l289) begin
              if(_zz_1[0]) begin
                regs_0 <= wbData;
              end
              if(_zz_1[1]) begin
                regs_1 <= wbData;
              end
              if(_zz_1[2]) begin
                regs_2 <= wbData;
              end
              if(_zz_1[3]) begin
                regs_3 <= wbData;
              end
              if(_zz_1[4]) begin
                regs_4 <= wbData;
              end
              if(_zz_1[5]) begin
                regs_5 <= wbData;
              end
              if(_zz_1[6]) begin
                regs_6 <= wbData;
              end
              if(_zz_1[7]) begin
                regs_7 <= wbData;
              end
              if(_zz_1[8]) begin
                regs_8 <= wbData;
              end
              if(_zz_1[9]) begin
                regs_9 <= wbData;
              end
              if(_zz_1[10]) begin
                regs_10 <= wbData;
              end
              if(_zz_1[11]) begin
                regs_11 <= wbData;
              end
              if(_zz_1[12]) begin
                regs_12 <= wbData;
              end
              if(_zz_1[13]) begin
                regs_13 <= wbData;
              end
              if(_zz_1[14]) begin
                regs_14 <= wbData;
              end
              if(_zz_1[15]) begin
                regs_15 <= wbData;
              end
              if(_zz_1[16]) begin
                regs_16 <= wbData;
              end
              if(_zz_1[17]) begin
                regs_17 <= wbData;
              end
              if(_zz_1[18]) begin
                regs_18 <= wbData;
              end
              if(_zz_1[19]) begin
                regs_19 <= wbData;
              end
              if(_zz_1[20]) begin
                regs_20 <= wbData;
              end
              if(_zz_1[21]) begin
                regs_21 <= wbData;
              end
              if(_zz_1[22]) begin
                regs_22 <= wbData;
              end
              if(_zz_1[23]) begin
                regs_23 <= wbData;
              end
              if(_zz_1[24]) begin
                regs_24 <= wbData;
              end
              if(_zz_1[25]) begin
                regs_25 <= wbData;
              end
              if(_zz_1[26]) begin
                regs_26 <= wbData;
              end
              if(_zz_1[27]) begin
                regs_27 <= wbData;
              end
              if(_zz_1[28]) begin
                regs_28 <= wbData;
              end
              if(_zz_1[29]) begin
                regs_29 <= wbData;
              end
              if(_zz_1[30]) begin
                regs_30 <= wbData;
              end
              if(_zz_1[31]) begin
                regs_31 <= wbData;
              end
            end
          end
        end
      end
    end
  end


endmodule
