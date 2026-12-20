// Generator : SpinalHDL v1.15.1    git head : 29acb00d94a438b959655fc7db981ac734c2d27c
// Component : RvSupersetCore
// Git hash  : d51d188130434954df08a9f3c69674693880733a

`timescale 1ns/1ps

module RvSupersetCore (
  input  wire          io_exStart,
  input  wire [4:0]    io_exOp,
  input  wire [63:0]   io_exA,
  input  wire [63:0]   io_exB,
  input  wire          io_zktMode,
  output wire          io_exBusy,
  output wire          io_exDone,
  output wire [63:0]   io_exResult,
  input  wire [63:0]   io_fetchPc,
  output wire          io_predTaken,
  output wire [63:0]   io_predTgt,
  input  wire          io_updValid,
  input  wire [63:0]   io_updPc,
  input  wire          io_updTaken,
  input  wire [63:0]   io_updTgt,
  input  wire          io_cfiCheckValid,
  input  wire          io_isSsPopChk,
  input  wire          io_isIndCall,
  input  wire          io_isLpad,
  input  wire [63:0]   io_raExpected,
  input  wire [63:0]   io_raShadowTop,
  output wire          io_cfiTrap,
  output wire [5:0]    io_cfiCause,
  output wire          io_elpState,
  output wire [63:0]   io_ptrMasked,
  input  wire          io_custValid,
  input  wire [6:0]    io_custOpcode,
  output wire [2:0]    io_roccHit,
  input  wire [38:0]   io_errInject,
  output wire          io_eccCe,
  output wire          io_eccUe,
  input  wire          io_busPending,
  input  wire          io_busRsp,
  output wire          io_busTimeout,
  output wire [3:0]    io_qosOut,
  output wire [63:0]   io_minstret,
  output wire [63:0]   io_mcycle,
  output wire [3:0]    io_traceHead,
  input  wire          clk,
  input  wire          resetn
);

  wire       [31:0]   ras_io_encData;
  wire       [3:0]    mmu_io_qosVal;
  wire                bpu_io_predTaken;
  wire       [63:0]   bpu_io_predTgt;
  wire                alu_io_busy;
  wire                alu_io_done;
  wire       [63:0]   alu_io_result;
  wire                cfi_io_cfiTrap;
  wire       [5:0]    cfi_io_cfiCause;
  wire                cfi_io_elpState;
  wire       [63:0]   cfi_io_ptrMasked;
  wire       [2:0]    cfi_io_roccHit;
  wire       [31:0]   ras_io_decWord;
  wire                ras_io_eccCe;
  wire                ras_io_eccUe;
  wire                ras_io_busTimeout;
  wire       [15:0]   ras_io_faultCnt;
  wire       [3:0]    mmu_io_qosOut;
  wire                mmu_io_sPmpFault;
  wire       [63:0]   mmu_io_minstret;
  wire       [63:0]   mmu_io_mcycle;
  wire       [3:0]    mmu_io_traceHead;
  wire       [63:0]   mmu_io_traceLastPc;

  FrontendBpu bpu (
    .io_fetchPc   (io_fetchPc[63:0]    ), //i
    .io_predTaken (bpu_io_predTaken    ), //o
    .io_predTgt   (bpu_io_predTgt[63:0]), //o
    .io_updValid  (io_updValid         ), //i
    .io_updPc     (io_updPc[63:0]      ), //i
    .io_updTaken  (io_updTaken         ), //i
    .io_updTgt    (io_updTgt[63:0]     ), //i
    .io_rasPush   (io_isIndCall        ), //i
    .io_rasPop    (io_isSsPopChk       ), //i
    .io_rasAddr   (io_raExpected[63:0] ), //i
    .clk          (clk                 ), //i
    .resetn       (resetn              )  //i
  );
  AluBitmanipMulDiv alu (
    .io_start   (io_exStart         ), //i
    .io_op      (io_exOp[4:0]       ), //i
    .io_a       (io_exA[63:0]       ), //i
    .io_b       (io_exB[63:0]       ), //i
    .io_zktMode (io_zktMode         ), //i
    .io_busy    (alu_io_busy        ), //o
    .io_done    (alu_io_done        ), //o
    .io_result  (alu_io_result[63:0]), //o
    .clk        (clk                ), //i
    .resetn     (resetn             )  //i
  );
  AtomicCryptoCfi cfi (
    .io_cfiCheckValid (io_cfiCheckValid      ), //i
    .io_isSsPopChk    (io_isSsPopChk         ), //i
    .io_isIndCall     (io_isIndCall          ), //i
    .io_isLpad        (io_isLpad             ), //i
    .io_raExpected    (io_raExpected[63:0]   ), //i
    .io_raShadowTop   (io_raShadowTop[63:0]  ), //i
    .io_ptrIn         (io_exA[63:0]          ), //i
    .io_ptrMaskBits   (6'h08                 ), //i
    .io_cfiTrap       (cfi_io_cfiTrap        ), //o
    .io_cfiCause      (cfi_io_cfiCause[5:0]  ), //o
    .io_elpState      (cfi_io_elpState       ), //o
    .io_ptrMasked     (cfi_io_ptrMasked[63:0]), //o
    .io_custValid     (io_custValid          ), //i
    .io_custOpcode    (io_custOpcode[6:0]    ), //i
    .io_roccHit       (cfi_io_roccHit[2:0]   ), //o
    .clk              (clk                   ), //i
    .resetn           (resetn                )  //i
  );
  RasSecdedWatchdog ras (
    .io_encData    (ras_io_encData[31:0] ), //i
    .io_errInject  (io_errInject[38:0]   ), //i
    .io_decWord    (ras_io_decWord[31:0] ), //o
    .io_eccCe      (ras_io_eccCe         ), //o
    .io_eccUe      (ras_io_eccUe         ), //o
    .io_busPending (io_busPending        ), //i
    .io_busRsp     (io_busRsp            ), //i
    .io_busTimeout (ras_io_busTimeout    ), //o
    .io_faultCnt   (ras_io_faultCnt[15:0]), //o
    .clk           (clk                  ), //i
    .resetn        (resetn               )  //i
  );
  PrivMmuPmp mmu (
    .io_retireValid (io_exDone               ), //i
    .io_retirePc    (io_fetchPc[63:0]        ), //i
    .io_isBranch    (io_updValid             ), //i
    .io_qosSet      (io_custValid            ), //i
    .io_qosVal      (mmu_io_qosVal[3:0]      ), //i
    .io_qosOut      (mmu_io_qosOut[3:0]      ), //o
    .io_privMode    (2'b01                   ), //i
    .io_sPmpAllow   (1'b1                    ), //i
    .io_reqIsExec   (1'b0                    ), //i
    .io_sPmpFault   (mmu_io_sPmpFault        ), //o
    .io_minstret    (mmu_io_minstret[63:0]   ), //o
    .io_mcycle      (mmu_io_mcycle[63:0]     ), //o
    .io_traceHead   (mmu_io_traceHead[3:0]   ), //o
    .io_traceLastPc (mmu_io_traceLastPc[63:0]), //o
    .clk            (clk                     ), //i
    .resetn         (resetn                  )  //i
  );
  assign io_predTaken = bpu_io_predTaken;
  assign io_predTgt = bpu_io_predTgt;
  assign io_exBusy = alu_io_busy;
  assign io_exDone = alu_io_done;
  assign io_exResult = alu_io_result;
  assign io_cfiTrap = cfi_io_cfiTrap;
  assign io_cfiCause = cfi_io_cfiCause;
  assign io_elpState = cfi_io_elpState;
  assign io_ptrMasked = cfi_io_ptrMasked;
  assign io_roccHit = cfi_io_roccHit;
  assign ras_io_encData = io_exA[31 : 0];
  assign io_eccCe = ras_io_eccCe;
  assign io_eccUe = ras_io_eccUe;
  assign io_busTimeout = ras_io_busTimeout;
  assign mmu_io_qosVal = io_exB[3 : 0];
  assign io_qosOut = mmu_io_qosOut;
  assign io_minstret = mmu_io_minstret;
  assign io_mcycle = mmu_io_mcycle;
  assign io_traceHead = mmu_io_traceHead;

endmodule

module PrivMmuPmp (
  input  wire          io_retireValid,
  input  wire [63:0]   io_retirePc,
  input  wire          io_isBranch,
  input  wire          io_qosSet,
  input  wire [3:0]    io_qosVal,
  output wire [3:0]    io_qosOut,
  input  wire [1:0]    io_privMode,
  input  wire          io_sPmpAllow,
  input  wire          io_reqIsExec,
  output wire          io_sPmpFault,
  output wire [63:0]   io_minstret,
  output wire [63:0]   io_mcycle,
  output wire [3:0]    io_traceHead,
  output wire [63:0]   io_traceLastPc,
  input  wire          clk,
  input  wire          resetn
);

  reg        [63:0]   _zz_io_traceLastPc;
  wire       [3:0]    _zz_io_traceLastPc_1;
  reg        [3:0]    qosR;
  reg        [63:0]   cycR;
  reg        [63:0]   insR;
  reg        [63:0]   trBuf_0;
  reg        [63:0]   trBuf_1;
  reg        [63:0]   trBuf_2;
  reg        [63:0]   trBuf_3;
  reg        [63:0]   trBuf_4;
  reg        [63:0]   trBuf_5;
  reg        [63:0]   trBuf_6;
  reg        [63:0]   trBuf_7;
  reg        [63:0]   trBuf_8;
  reg        [63:0]   trBuf_9;
  reg        [63:0]   trBuf_10;
  reg        [63:0]   trBuf_11;
  reg        [63:0]   trBuf_12;
  reg        [63:0]   trBuf_13;
  reg        [63:0]   trBuf_14;
  reg        [63:0]   trBuf_15;
  reg        [3:0]    trPtr;
  wire                when_PrivMmuPmp_l42;
  wire       [15:0]   _zz_1;

  assign _zz_io_traceLastPc_1 = (trPtr - 4'b0001);
  always @(*) begin
    case(_zz_io_traceLastPc_1)
      4'b0000 : _zz_io_traceLastPc = trBuf_0;
      4'b0001 : _zz_io_traceLastPc = trBuf_1;
      4'b0010 : _zz_io_traceLastPc = trBuf_2;
      4'b0011 : _zz_io_traceLastPc = trBuf_3;
      4'b0100 : _zz_io_traceLastPc = trBuf_4;
      4'b0101 : _zz_io_traceLastPc = trBuf_5;
      4'b0110 : _zz_io_traceLastPc = trBuf_6;
      4'b0111 : _zz_io_traceLastPc = trBuf_7;
      4'b1000 : _zz_io_traceLastPc = trBuf_8;
      4'b1001 : _zz_io_traceLastPc = trBuf_9;
      4'b1010 : _zz_io_traceLastPc = trBuf_10;
      4'b1011 : _zz_io_traceLastPc = trBuf_11;
      4'b1100 : _zz_io_traceLastPc = trBuf_12;
      4'b1101 : _zz_io_traceLastPc = trBuf_13;
      4'b1110 : _zz_io_traceLastPc = trBuf_14;
      default : _zz_io_traceLastPc = trBuf_15;
    endcase
  end

  assign io_qosOut = qosR;
  assign io_sPmpFault = (((1'b1 && (io_privMode == 2'b01)) && io_reqIsExec) && (! io_sPmpAllow));
  assign io_mcycle = cycR;
  assign io_minstret = insR;
  assign when_PrivMmuPmp_l42 = (io_retireValid && io_isBranch);
  assign _zz_1 = ({15'd0,1'b1} <<< trPtr);
  assign io_traceHead = trPtr;
  assign io_traceLastPc = _zz_io_traceLastPc;
  always @(posedge clk) begin
    if(!resetn) begin
      qosR <= 4'b0000;
      cycR <= 64'h0;
      insR <= 64'h0;
      trBuf_0 <= 64'h0;
      trBuf_1 <= 64'h0;
      trBuf_2 <= 64'h0;
      trBuf_3 <= 64'h0;
      trBuf_4 <= 64'h0;
      trBuf_5 <= 64'h0;
      trBuf_6 <= 64'h0;
      trBuf_7 <= 64'h0;
      trBuf_8 <= 64'h0;
      trBuf_9 <= 64'h0;
      trBuf_10 <= 64'h0;
      trBuf_11 <= 64'h0;
      trBuf_12 <= 64'h0;
      trBuf_13 <= 64'h0;
      trBuf_14 <= 64'h0;
      trBuf_15 <= 64'h0;
      trPtr <= 4'b0000;
    end else begin
      if(io_qosSet) begin
        qosR <= io_qosVal;
      end
      cycR <= (cycR + 64'h0000000000000001);
      if(io_retireValid) begin
        insR <= (insR + 64'h0000000000000001);
      end
      if(when_PrivMmuPmp_l42) begin
        if(_zz_1[0]) begin
          trBuf_0 <= io_retirePc;
        end
        if(_zz_1[1]) begin
          trBuf_1 <= io_retirePc;
        end
        if(_zz_1[2]) begin
          trBuf_2 <= io_retirePc;
        end
        if(_zz_1[3]) begin
          trBuf_3 <= io_retirePc;
        end
        if(_zz_1[4]) begin
          trBuf_4 <= io_retirePc;
        end
        if(_zz_1[5]) begin
          trBuf_5 <= io_retirePc;
        end
        if(_zz_1[6]) begin
          trBuf_6 <= io_retirePc;
        end
        if(_zz_1[7]) begin
          trBuf_7 <= io_retirePc;
        end
        if(_zz_1[8]) begin
          trBuf_8 <= io_retirePc;
        end
        if(_zz_1[9]) begin
          trBuf_9 <= io_retirePc;
        end
        if(_zz_1[10]) begin
          trBuf_10 <= io_retirePc;
        end
        if(_zz_1[11]) begin
          trBuf_11 <= io_retirePc;
        end
        if(_zz_1[12]) begin
          trBuf_12 <= io_retirePc;
        end
        if(_zz_1[13]) begin
          trBuf_13 <= io_retirePc;
        end
        if(_zz_1[14]) begin
          trBuf_14 <= io_retirePc;
        end
        if(_zz_1[15]) begin
          trBuf_15 <= io_retirePc;
        end
        trPtr <= (trPtr + 4'b0001);
      end
    end
  end


endmodule

module RasSecdedWatchdog (
  input  wire [31:0]   io_encData,
  input  wire [38:0]   io_errInject,
  output wire [31:0]   io_decWord,
  output wire          io_eccCe,
  output wire          io_eccUe,
  input  wire          io_busPending,
  input  wire          io_busRsp,
  output wire          io_busTimeout,
  output wire [15:0]   io_faultCnt,
  input  wire          clk,
  input  wire          resetn
);

  wire                _zz_encoded;
  wire                _zz_encoded_1;
  wire                _zz_encoded_2;
  wire                _zz_encoded_3;
  wire                _zz_encoded_4;
  wire                _zz_encoded_5;
  wire                _zz_encoded_6;
  wire                _zz_encoded_7;
  wire                _zz_encoded_8;
  wire                _zz_encoded_9;
  wire                _zz_encoded_10;
  wire                _zz_encoded_11;
  wire                _zz_encoded_12;
  wire                _zz_encoded_13;
  wire                _zz_encoded_14;
  wire                _zz_encoded_15;
  wire                _zz_encoded_16;
  wire                _zz_encoded_17;
  wire                _zz_encoded_18;
  wire                _zz_encoded_19;
  wire                _zz_encoded_20;
  wire                _zz_encoded_21;
  wire                _zz_encoded_22;
  wire                _zz_encoded_23;
  wire                _zz_encoded_24;
  wire                _zz_encoded_25;
  wire                _zz_encoded_26;
  wire                _zz_encoded_27;
  wire                _zz_encoded_28;
  wire                _zz_encoded_29;
  wire                _zz_encoded_30;
  wire                _zz_encoded_31;
  wire                _zz_encoded_32;
  wire                _zz_encoded_33;
  wire                _zz_encoded_34;
  wire                _zz_encoded_35;
  wire                _zz_encoded_36;
  wire                _zz_encoded_37;
  wire                _zz_encoded_38;
  wire       [0:0]    _zz_encoded_39;
  wire                _zz_encoded_40;
  wire                _zz_encoded_41;
  wire                _zz_encoded_42;
  wire                _zz_encoded_43;
  wire                _zz_encoded_44;
  wire                _zz_encoded_45;
  wire                _zz_encoded_46;
  wire                _zz_encoded_47;
  wire       [1:0]    _zz_encoded_48;
  wire                _zz_encoded_49;
  wire                _zz_encoded_50;
  wire                _zz_encoded_51;
  wire                _zz_encoded_52;
  wire                _zz_encoded_53;
  wire                _zz_encoded_54;
  wire                _zz_encoded_55;
  wire                _zz_encoded_56;
  wire                _zz_encoded_57;
  wire                _zz_encoded_58;
  wire                _zz_encoded_59;
  wire                _zz_encoded_60;
  wire                _zz_encoded_61;
  wire                _zz_encoded_62;
  wire                _zz_encoded_63;
  wire                _zz_encoded_64;
  wire                _zz_syn;
  wire                _zz_syn_1;
  wire                _zz_syn_2;
  wire                _zz_syn_3;
  wire                _zz_syn_4;
  wire                _zz_syn_5;
  wire                _zz_syn_6;
  wire                _zz_syn_7;
  wire                _zz_syn_8;
  wire                _zz_syn_9;
  wire                _zz_syn_10;
  wire                _zz_syn_11;
  wire                _zz_syn_12;
  wire                _zz_syn_13;
  wire                _zz_syn_14;
  wire                _zz_syn_15;
  wire                _zz_syn_16;
  wire                _zz_syn_17;
  wire                _zz_syn_18;
  wire                _zz_syn_19;
  wire                _zz_syn_20;
  wire                _zz_syn_21;
  wire                _zz_syn_22;
  wire                _zz_syn_23;
  wire                _zz_syn_24;
  wire                _zz_syn_25;
  wire                _zz_syn_26;
  wire                _zz_syn_27;
  wire                _zz_syn_28;
  wire                _zz_syn_29;
  wire                _zz_syn_30;
  wire                _zz_syn_31;
  wire                _zz_syn_32;
  wire                _zz_syn_33;
  wire                _zz_syn_34;
  wire                _zz_syn_35;
  wire                _zz_syn_36;
  wire                _zz_syn_37;
  wire                _zz_syn_38;
  wire       [0:0]    _zz_syn_39;
  wire                _zz_syn_40;
  wire                _zz_syn_41;
  wire                _zz_syn_42;
  wire                _zz_syn_43;
  wire                _zz_syn_44;
  wire                _zz_syn_45;
  wire                _zz_syn_46;
  wire                _zz_syn_47;
  wire       [1:0]    _zz_syn_48;
  wire                _zz_syn_49;
  wire                _zz_syn_50;
  wire                _zz_syn_51;
  wire                _zz_syn_52;
  wire                _zz_syn_53;
  wire                _zz_syn_54;
  wire                _zz_syn_55;
  wire                _zz_syn_56;
  wire                _zz_syn_57;
  wire                _zz_syn_58;
  wire                _zz_syn_59;
  wire                _zz_syn_60;
  wire                _zz_syn_61;
  wire                _zz_syn_62;
  wire                _zz_syn_63;
  wire                _zz_syn_64;
  wire       [38:0]   encoded;
  wire       [31:0]   rawD;
  wire       [6:0]    rawP;
  wire       [6:0]    syn;
  wire                nz;
  wire                oddP;
  wire                ce;
  wire                ue;
  reg        [31:0]   fixMask;
  reg        [15:0]   wdCnt;
  reg                 wdErr;
  reg        [15:0]   fCnt;
  wire                when_RasSecdedWatchdog_l60;
  wire                when_RasSecdedWatchdog_l61;
  wire                when_RasSecdedWatchdog_l72;

  assign _zz_encoded = (((_zz_encoded_1 ^ _zz_encoded_8) ^ io_encData[20]) ^ io_encData[21]);
  assign _zz_encoded_9 = io_encData[23];
  assign _zz_encoded_10 = (((_zz_encoded_11 ^ _zz_encoded_18) ^ io_encData[22]) ^ io_encData[24]);
  assign _zz_encoded_19 = io_encData[27];
  assign _zz_encoded_20 = (((_zz_encoded_21 ^ _zz_encoded_28) ^ io_encData[22]) ^ io_encData[25]);
  assign _zz_encoded_29 = io_encData[28];
  assign _zz_encoded_30 = (((_zz_encoded_31 ^ _zz_encoded_38) ^ io_encData[25]) ^ io_encData[29]);
  assign _zz_encoded_39 = ((_zz_encoded_40 ^ _zz_encoded_47) ^ io_encData[29]);
  assign _zz_encoded_48 = {(_zz_encoded_49 ^ _zz_encoded_56),(_zz_encoded_57 ^ _zz_encoded_64)};
  assign _zz_encoded_1 = (((_zz_encoded_2 ^ _zz_encoded_7) ^ io_encData[11]) ^ io_encData[13]);
  assign _zz_encoded_8 = io_encData[16];
  assign _zz_encoded_11 = (((_zz_encoded_12 ^ _zz_encoded_17) ^ io_encData[14]) ^ io_encData[17]);
  assign _zz_encoded_18 = io_encData[20];
  assign _zz_encoded_21 = (((_zz_encoded_22 ^ _zz_encoded_27) ^ io_encData[15]) ^ io_encData[18]);
  assign _zz_encoded_28 = io_encData[21];
  assign _zz_encoded_31 = (((_zz_encoded_32 ^ _zz_encoded_37) ^ io_encData[19]) ^ io_encData[23]);
  assign _zz_encoded_38 = io_encData[24];
  assign _zz_encoded_40 = (((_zz_encoded_41 ^ _zz_encoded_46) ^ io_encData[26]) ^ io_encData[27]);
  assign _zz_encoded_47 = io_encData[28];
  assign _zz_encoded_49 = (((_zz_encoded_50 ^ _zz_encoded_55) ^ io_encData[19]) ^ io_encData[30]);
  assign _zz_encoded_56 = io_encData[31];
  assign _zz_encoded_57 = (((_zz_encoded_58 ^ _zz_encoded_63) ^ io_encData[29]) ^ io_encData[30]);
  assign _zz_encoded_64 = io_encData[31];
  assign _zz_encoded_2 = (((_zz_encoded_3 ^ _zz_encoded_6) ^ io_encData[5]) ^ io_encData[7]);
  assign _zz_encoded_7 = io_encData[10];
  assign _zz_encoded_12 = (((_zz_encoded_13 ^ _zz_encoded_16) ^ io_encData[8]) ^ io_encData[10]);
  assign _zz_encoded_17 = io_encData[12];
  assign _zz_encoded_22 = (((_zz_encoded_23 ^ _zz_encoded_26) ^ io_encData[9]) ^ io_encData[11]);
  assign _zz_encoded_27 = io_encData[12];
  assign _zz_encoded_32 = (((_zz_encoded_33 ^ _zz_encoded_36) ^ io_encData[13]) ^ io_encData[14]);
  assign _zz_encoded_37 = io_encData[15];
  assign _zz_encoded_41 = (((_zz_encoded_42 ^ _zz_encoded_45) ^ io_encData[17]) ^ io_encData[18]);
  assign _zz_encoded_46 = io_encData[19];
  assign _zz_encoded_50 = (((_zz_encoded_51 ^ _zz_encoded_54) ^ io_encData[16]) ^ io_encData[17]);
  assign _zz_encoded_55 = io_encData[18];
  assign _zz_encoded_58 = (((_zz_encoded_59 ^ _zz_encoded_62) ^ io_encData[26]) ^ io_encData[27]);
  assign _zz_encoded_63 = io_encData[28];
  assign _zz_encoded_3 = (((_zz_encoded_4 ^ _zz_encoded_5) ^ io_encData[1]) ^ io_encData[2]);
  assign _zz_encoded_6 = io_encData[4];
  assign _zz_encoded_13 = (((_zz_encoded_14 ^ _zz_encoded_15) ^ io_encData[3]) ^ io_encData[4]);
  assign _zz_encoded_16 = io_encData[6];
  assign _zz_encoded_23 = (((_zz_encoded_24 ^ _zz_encoded_25) ^ io_encData[3]) ^ io_encData[5]);
  assign _zz_encoded_26 = io_encData[6];
  assign _zz_encoded_33 = (((_zz_encoded_34 ^ _zz_encoded_35) ^ io_encData[7]) ^ io_encData[8]);
  assign _zz_encoded_36 = io_encData[9];
  assign _zz_encoded_42 = (((_zz_encoded_43 ^ _zz_encoded_44) ^ io_encData[8]) ^ io_encData[9]);
  assign _zz_encoded_45 = io_encData[16];
  assign _zz_encoded_51 = (((_zz_encoded_52 ^ _zz_encoded_53) ^ io_encData[13]) ^ io_encData[14]);
  assign _zz_encoded_54 = io_encData[15];
  assign _zz_encoded_59 = (((_zz_encoded_60 ^ _zz_encoded_61) ^ io_encData[23]) ^ io_encData[24]);
  assign _zz_encoded_62 = io_encData[25];
  assign _zz_encoded_4 = 1'b0;
  assign _zz_encoded_5 = io_encData[0];
  assign _zz_encoded_14 = (1'b0 ^ io_encData[0]);
  assign _zz_encoded_15 = io_encData[1];
  assign _zz_encoded_24 = (1'b0 ^ io_encData[0]);
  assign _zz_encoded_25 = io_encData[2];
  assign _zz_encoded_34 = ((1'b0 ^ io_encData[1]) ^ io_encData[2]);
  assign _zz_encoded_35 = io_encData[3];
  assign _zz_encoded_43 = (((1'b0 ^ io_encData[4]) ^ io_encData[5]) ^ io_encData[6]);
  assign _zz_encoded_44 = io_encData[7];
  assign _zz_encoded_52 = ((1'b0 ^ io_encData[10]) ^ io_encData[11]);
  assign _zz_encoded_53 = io_encData[12];
  assign _zz_encoded_60 = ((1'b0 ^ io_encData[20]) ^ io_encData[21]);
  assign _zz_encoded_61 = io_encData[22];
  assign _zz_syn = (((_zz_syn_1 ^ _zz_syn_8) ^ rawD[20]) ^ rawD[21]);
  assign _zz_syn_9 = rawD[23];
  assign _zz_syn_10 = (((_zz_syn_11 ^ _zz_syn_18) ^ rawD[22]) ^ rawD[24]);
  assign _zz_syn_19 = rawD[27];
  assign _zz_syn_20 = (((_zz_syn_21 ^ _zz_syn_28) ^ rawD[22]) ^ rawD[25]);
  assign _zz_syn_29 = rawD[28];
  assign _zz_syn_30 = (((_zz_syn_31 ^ _zz_syn_38) ^ rawD[25]) ^ rawD[29]);
  assign _zz_syn_39 = ((_zz_syn_40 ^ _zz_syn_47) ^ rawD[29]);
  assign _zz_syn_48 = {(_zz_syn_49 ^ _zz_syn_56),(_zz_syn_57 ^ _zz_syn_64)};
  assign _zz_syn_1 = (((_zz_syn_2 ^ _zz_syn_7) ^ rawD[11]) ^ rawD[13]);
  assign _zz_syn_8 = rawD[16];
  assign _zz_syn_11 = (((_zz_syn_12 ^ _zz_syn_17) ^ rawD[14]) ^ rawD[17]);
  assign _zz_syn_18 = rawD[20];
  assign _zz_syn_21 = (((_zz_syn_22 ^ _zz_syn_27) ^ rawD[15]) ^ rawD[18]);
  assign _zz_syn_28 = rawD[21];
  assign _zz_syn_31 = (((_zz_syn_32 ^ _zz_syn_37) ^ rawD[19]) ^ rawD[23]);
  assign _zz_syn_38 = rawD[24];
  assign _zz_syn_40 = (((_zz_syn_41 ^ _zz_syn_46) ^ rawD[26]) ^ rawD[27]);
  assign _zz_syn_47 = rawD[28];
  assign _zz_syn_49 = (((_zz_syn_50 ^ _zz_syn_55) ^ rawD[19]) ^ rawD[30]);
  assign _zz_syn_56 = rawD[31];
  assign _zz_syn_57 = (((_zz_syn_58 ^ _zz_syn_63) ^ rawD[29]) ^ rawD[30]);
  assign _zz_syn_64 = rawD[31];
  assign _zz_syn_2 = (((_zz_syn_3 ^ _zz_syn_6) ^ rawD[5]) ^ rawD[7]);
  assign _zz_syn_7 = rawD[10];
  assign _zz_syn_12 = (((_zz_syn_13 ^ _zz_syn_16) ^ rawD[8]) ^ rawD[10]);
  assign _zz_syn_17 = rawD[12];
  assign _zz_syn_22 = (((_zz_syn_23 ^ _zz_syn_26) ^ rawD[9]) ^ rawD[11]);
  assign _zz_syn_27 = rawD[12];
  assign _zz_syn_32 = (((_zz_syn_33 ^ _zz_syn_36) ^ rawD[13]) ^ rawD[14]);
  assign _zz_syn_37 = rawD[15];
  assign _zz_syn_41 = (((_zz_syn_42 ^ _zz_syn_45) ^ rawD[17]) ^ rawD[18]);
  assign _zz_syn_46 = rawD[19];
  assign _zz_syn_50 = (((_zz_syn_51 ^ _zz_syn_54) ^ rawD[16]) ^ rawD[17]);
  assign _zz_syn_55 = rawD[18];
  assign _zz_syn_58 = (((_zz_syn_59 ^ _zz_syn_62) ^ rawD[26]) ^ rawD[27]);
  assign _zz_syn_63 = rawD[28];
  assign _zz_syn_3 = (((_zz_syn_4 ^ _zz_syn_5) ^ rawD[1]) ^ rawD[2]);
  assign _zz_syn_6 = rawD[4];
  assign _zz_syn_13 = (((_zz_syn_14 ^ _zz_syn_15) ^ rawD[3]) ^ rawD[4]);
  assign _zz_syn_16 = rawD[6];
  assign _zz_syn_23 = (((_zz_syn_24 ^ _zz_syn_25) ^ rawD[3]) ^ rawD[5]);
  assign _zz_syn_26 = rawD[6];
  assign _zz_syn_33 = (((_zz_syn_34 ^ _zz_syn_35) ^ rawD[7]) ^ rawD[8]);
  assign _zz_syn_36 = rawD[9];
  assign _zz_syn_42 = (((_zz_syn_43 ^ _zz_syn_44) ^ rawD[8]) ^ rawD[9]);
  assign _zz_syn_45 = rawD[16];
  assign _zz_syn_51 = (((_zz_syn_52 ^ _zz_syn_53) ^ rawD[13]) ^ rawD[14]);
  assign _zz_syn_54 = rawD[15];
  assign _zz_syn_59 = (((_zz_syn_60 ^ _zz_syn_61) ^ rawD[23]) ^ rawD[24]);
  assign _zz_syn_62 = rawD[25];
  assign _zz_syn_4 = 1'b0;
  assign _zz_syn_5 = rawD[0];
  assign _zz_syn_14 = (1'b0 ^ rawD[0]);
  assign _zz_syn_15 = rawD[1];
  assign _zz_syn_24 = (1'b0 ^ rawD[0]);
  assign _zz_syn_25 = rawD[2];
  assign _zz_syn_34 = ((1'b0 ^ rawD[1]) ^ rawD[2]);
  assign _zz_syn_35 = rawD[3];
  assign _zz_syn_43 = (((1'b0 ^ rawD[4]) ^ rawD[5]) ^ rawD[6]);
  assign _zz_syn_44 = rawD[7];
  assign _zz_syn_52 = ((1'b0 ^ rawD[10]) ^ rawD[11]);
  assign _zz_syn_53 = rawD[12];
  assign _zz_syn_60 = ((1'b0 ^ rawD[20]) ^ rawD[21]);
  assign _zz_syn_61 = rawD[22];
  assign encoded = ({(((_zz_encoded ^ _zz_encoded_9) ^ io_encData[26]) ^ io_encData[30]),((_zz_encoded_10 ^ _zz_encoded_19) ^ io_encData[31]),(_zz_encoded_20 ^ _zz_encoded_29),_zz_encoded_30,_zz_encoded_39,(_zz_encoded_49 ^ _zz_encoded_56),(_zz_encoded_57 ^ _zz_encoded_64),io_encData} ^ io_errInject);
  assign rawD = encoded[31 : 0];
  assign rawP = encoded[38 : 32];
  assign syn = (rawP ^ {(((_zz_syn ^ _zz_syn_9) ^ rawD[26]) ^ rawD[30]),((_zz_syn_10 ^ _zz_syn_19) ^ rawD[31]),(_zz_syn_20 ^ _zz_syn_29),_zz_syn_30,_zz_syn_39,(_zz_syn_49 ^ _zz_syn_56),(_zz_syn_57 ^ _zz_syn_64)});
  assign nz = (syn != 7'h0);
  assign oddP = (^syn);
  assign ce = (nz && oddP);
  assign ue = (nz && (! oddP));
  always @(*) begin
    fixMask[0] = (ce && (syn == 7'h07));
    fixMask[1] = (ce && (syn == 7'h0b));
    fixMask[2] = (ce && (syn == 7'h0d));
    fixMask[3] = (ce && (syn == 7'h0e));
    fixMask[4] = (ce && (syn == 7'h13));
    fixMask[5] = (ce && (syn == 7'h15));
    fixMask[6] = (ce && (syn == 7'h16));
    fixMask[7] = (ce && (syn == 7'h19));
    fixMask[8] = (ce && (syn == 7'h1a));
    fixMask[9] = (ce && (syn == 7'h1c));
    fixMask[10] = (ce && (syn == 7'h23));
    fixMask[11] = (ce && (syn == 7'h25));
    fixMask[12] = (ce && (syn == 7'h26));
    fixMask[13] = (ce && (syn == 7'h29));
    fixMask[14] = (ce && (syn == 7'h2a));
    fixMask[15] = (ce && (syn == 7'h2c));
    fixMask[16] = (ce && (syn == 7'h31));
    fixMask[17] = (ce && (syn == 7'h32));
    fixMask[18] = (ce && (syn == 7'h34));
    fixMask[19] = (ce && (syn == 7'h38));
    fixMask[20] = (ce && (syn == 7'h43));
    fixMask[21] = (ce && (syn == 7'h45));
    fixMask[22] = (ce && (syn == 7'h46));
    fixMask[23] = (ce && (syn == 7'h49));
    fixMask[24] = (ce && (syn == 7'h4a));
    fixMask[25] = (ce && (syn == 7'h4c));
    fixMask[26] = (ce && (syn == 7'h51));
    fixMask[27] = (ce && (syn == 7'h52));
    fixMask[28] = (ce && (syn == 7'h54));
    fixMask[29] = (ce && (syn == 7'h58));
    fixMask[30] = (ce && (syn == 7'h61));
    fixMask[31] = (ce && (syn == 7'h62));
  end

  assign io_decWord = (rawD ^ fixMask);
  assign io_eccCe = ce;
  assign io_eccUe = ue;
  assign when_RasSecdedWatchdog_l60 = (io_busPending && (! io_busRsp));
  assign when_RasSecdedWatchdog_l61 = (16'h0040 <= wdCnt);
  assign when_RasSecdedWatchdog_l72 = (ce || ue);
  assign io_busTimeout = wdErr;
  assign io_faultCnt = fCnt;
  always @(posedge clk) begin
    if(!resetn) begin
      wdCnt <= 16'h0;
      wdErr <= 1'b0;
      fCnt <= 16'h0;
    end else begin
      if(when_RasSecdedWatchdog_l60) begin
        if(when_RasSecdedWatchdog_l61) begin
          wdErr <= 1'b1;
          wdCnt <= 16'h0;
          fCnt <= (fCnt + 16'h0001);
        end else begin
          wdCnt <= (wdCnt + 16'h0001);
        end
      end else begin
        wdCnt <= 16'h0;
        if(io_busRsp) begin
          wdErr <= 1'b0;
        end
      end
      if(when_RasSecdedWatchdog_l72) begin
        fCnt <= (fCnt + 16'h0001);
      end
    end
  end


endmodule

module AtomicCryptoCfi (
  input  wire          io_cfiCheckValid,
  input  wire          io_isSsPopChk,
  input  wire          io_isIndCall,
  input  wire          io_isLpad,
  input  wire [63:0]   io_raExpected,
  input  wire [63:0]   io_raShadowTop,
  input  wire [63:0]   io_ptrIn,
  input  wire [5:0]    io_ptrMaskBits,
  output wire          io_cfiTrap,
  output wire [5:0]    io_cfiCause,
  output wire          io_elpState,
  output wire [63:0]   io_ptrMasked,
  input  wire          io_custValid,
  input  wire [6:0]    io_custOpcode,
  output reg  [2:0]    io_roccHit,
  input  wire          clk,
  input  wire          resetn
);

  wire       [63:0]   _zz_masked;
  reg                 elpR;
  wire                ssMismatch;
  wire                lpMismatch;
  wire                when_AtomicCryptoCfi_l32;
  wire                when_AtomicCryptoCfi_l34;
  wire       [63:0]   masked;

  assign _zz_masked = (io_ptrIn <<< io_ptrMaskBits);
  assign ssMismatch = (((1'b1 && io_cfiCheckValid) && io_isSsPopChk) && (io_raExpected != io_raShadowTop));
  assign lpMismatch = (((1'b1 && io_cfiCheckValid) && elpR) && (! io_isLpad));
  assign when_AtomicCryptoCfi_l32 = (io_isIndCall && 1'b1);
  assign when_AtomicCryptoCfi_l34 = (io_isLpad || lpMismatch);
  assign io_cfiTrap = (ssMismatch || lpMismatch);
  assign io_cfiCause = ((ssMismatch || lpMismatch) ? 6'h12 : 6'h0);
  assign io_elpState = elpR;
  assign masked = (_zz_masked >>> io_ptrMaskBits);
  assign io_ptrMasked = masked;
  always @(*) begin
    io_roccHit[0] = (io_custValid && (io_custOpcode == 7'h0b));
    io_roccHit[1] = (io_custValid && (io_custOpcode == 7'h2b));
    io_roccHit[2] = (io_custValid && (io_custOpcode == 7'h5b));
  end

  always @(posedge clk) begin
    if(!resetn) begin
      elpR <= 1'b0;
    end else begin
      if(io_cfiCheckValid) begin
        if(when_AtomicCryptoCfi_l32) begin
          elpR <= 1'b1;
        end else begin
          if(when_AtomicCryptoCfi_l34) begin
            elpR <= 1'b0;
          end
        end
      end
    end
  end


endmodule

module AluBitmanipMulDiv (
  input  wire          io_start,
  input  wire [4:0]    io_op,
  input  wire [63:0]   io_a,
  input  wire [63:0]   io_b,
  input  wire          io_zktMode,
  output wire          io_busy,
  output wire          io_done,
  output wire [63:0]   io_result,
  input  wire          clk,
  input  wire          resetn
);

  wire       [63:0]   _zz_combRes;
  wire       [127:0]  _zz_combRes_1;
  wire       [63:0]   _zz_combRes_2;
  wire       [63:0]   _zz_combRes_3;
  wire       [63:0]   _zz_combRes_4;
  wire       [63:0]   _zz_combRes_5;
  wire       [63:0]   _zz_combRes_6;
  wire                _zz_combRes_7;
  wire       [63:0]   _zz_combRes_8;
  wire       [63:0]   _zz_combRes_9;
  wire       [63:0]   _zz_combRes_10;
  wire       [63:0]   _zz_combRes_11;
  wire       [63:0]   _zz_combRes_12;
  wire       [63:0]   _zz_combRes_13;
  wire       [63:0]   _zz_combRes_14;
  wire       [63:0]   _zz_combRes_15;
  wire       [63:0]   _zz_combRes_16;
  wire       [63:0]   _zz_combRes_17;
  wire                _zz_combRes_18;
  wire       [63:0]   _zz_combRes_19;
  wire       [63:0]   _zz_combRes_20;
  wire       [63:0]   _zz_combRes_21;
  wire       [63:0]   _zz_combRes_22;
  wire       [63:0]   _zz_combRes_23;
  wire       [63:0]   _zz_combRes_24;
  wire       [63:0]   _zz_combRes_25;
  reg        [63:0]   combRes;
  reg                 divBusy;
  reg        [3:0]    divCnt;
  reg                 divDone;
  reg        [63:0]   divRem;
  reg        [63:0]   divQuo;
  reg        [63:0]   divDen;
  reg                 divZkt;
  reg        [63:0]   resReg;
  wire                isDiv;
  wire                when_AluBitmanipMulDiv_l55;
  wire       [3:0]    _zz_divCnt;
  wire                when_AluBitmanipMulDiv_l67;
  wire                when_AluBitmanipMulDiv_l74;

  assign _zz_combRes = (io_a <<< 1);
  assign _zz_combRes_1 = (io_a * io_b);
  assign _zz_combRes_4 = (io_a <<< 0);
  assign _zz_combRes_6 = (io_a <<< 1);
  assign _zz_combRes_8 = (io_a <<< 2);
  assign _zz_combRes_10 = (io_a <<< 3);
  assign _zz_combRes_11 = (io_a <<< 4);
  assign _zz_combRes_12 = (io_a <<< 5);
  assign _zz_combRes_13 = (io_a <<< 6);
  assign _zz_combRes_14 = (io_a <<< 7);
  assign _zz_combRes_15 = (io_a <<< 8);
  assign _zz_combRes_17 = (io_a <<< 9);
  assign _zz_combRes_19 = (io_a <<< 10);
  assign _zz_combRes_21 = (io_a <<< 11);
  assign _zz_combRes_22 = (io_a <<< 12);
  assign _zz_combRes_23 = (io_a <<< 13);
  assign _zz_combRes_24 = (io_a <<< 14);
  assign _zz_combRes_25 = (io_a <<< 15);
  assign _zz_combRes_2 = ((((((((_zz_combRes_3 ^ _zz_combRes_5) ^ (_zz_combRes_7 ? _zz_combRes_8 : _zz_combRes_9)) ^ (io_b[3] ? _zz_combRes_10 : 64'h0)) ^ (io_b[4] ? _zz_combRes_11 : 64'h0)) ^ (io_b[5] ? _zz_combRes_12 : 64'h0)) ^ (io_b[6] ? _zz_combRes_13 : 64'h0)) ^ (io_b[7] ? _zz_combRes_14 : 64'h0)) ^ (io_b[8] ? _zz_combRes_15 : 64'h0));
  assign _zz_combRes_16 = (io_b[9] ? _zz_combRes_17 : 64'h0);
  assign _zz_combRes_18 = io_b[10];
  assign _zz_combRes_20 = 64'h0;
  assign _zz_combRes_3 = (64'h0 ^ (io_b[0] ? _zz_combRes_4 : 64'h0));
  assign _zz_combRes_5 = (io_b[1] ? _zz_combRes_6 : 64'h0);
  assign _zz_combRes_7 = io_b[2];
  assign _zz_combRes_9 = 64'h0;
  always @(*) begin
    combRes = 64'h0;
    case(io_op)
      5'h0 : begin
        combRes = (io_a + io_b);
      end
      5'h01 : begin
        combRes = (io_a - io_b);
      end
      5'h02 : begin
        combRes = (io_a & io_b);
      end
      5'h03 : begin
        combRes = (io_a | io_b);
      end
      5'h04 : begin
        combRes = (io_a ^ io_b);
      end
      5'h05 : begin
        combRes = (_zz_combRes + io_b);
      end
      5'h06 : begin
        combRes = ((io_b == 64'h0) ? 64'h0 : io_a);
      end
      5'h07 : begin
        combRes = ((io_b != 64'h0) ? 64'h0 : io_a);
      end
      5'h08 : begin
        combRes = _zz_combRes_1[63:0];
      end
      5'h0a : begin
        combRes = (((((((_zz_combRes_2 ^ _zz_combRes_16) ^ (_zz_combRes_18 ? _zz_combRes_19 : _zz_combRes_20)) ^ (io_b[11] ? _zz_combRes_21 : 64'h0)) ^ (io_b[12] ? _zz_combRes_22 : 64'h0)) ^ (io_b[13] ? _zz_combRes_23 : 64'h0)) ^ (io_b[14] ? _zz_combRes_24 : 64'h0)) ^ (io_b[15] ? _zz_combRes_25 : 64'h0));
      end
      default : begin
        combRes = (io_a + io_b);
      end
    endcase
  end

  assign isDiv = (io_op == 5'h09);
  assign when_AluBitmanipMulDiv_l55 = ((io_start && isDiv) && (! divBusy));
  assign _zz_divCnt = (divCnt + 4'b0001);
  assign when_AluBitmanipMulDiv_l67 = ((_zz_divCnt == 4'b1000) || ((! divZkt) && ((divDen == 64'h0) || (divQuo < divDen))));
  assign when_AluBitmanipMulDiv_l74 = (io_start && (! isDiv));
  assign io_busy = divBusy;
  assign io_done = divDone;
  assign io_result = resReg;
  always @(posedge clk) begin
    if(!resetn) begin
      divBusy <= 1'b0;
      divCnt <= 4'b0000;
      divDone <= 1'b0;
      divRem <= 64'h0;
      divQuo <= 64'h0;
      divDen <= 64'h0;
      divZkt <= 1'b0;
      resReg <= 64'h0;
    end else begin
      divDone <= 1'b0;
      if(when_AluBitmanipMulDiv_l55) begin
        divBusy <= 1'b1;
        divCnt <= 4'b0000;
        divZkt <= (io_zktMode || 1'b1);
        divDen <= io_b;
        divRem <= 64'h0;
        divQuo <= io_a;
      end else begin
        if(divBusy) begin
          divCnt <= _zz_divCnt;
          if(when_AluBitmanipMulDiv_l67) begin
            divBusy <= 1'b0;
            divDone <= 1'b1;
            resReg <= ((divDen == 64'h0) ? 64'hffffffffffffffff : divQuo);
          end else begin
            divQuo <= (divQuo >>> 1);
          end
        end else begin
          if(when_AluBitmanipMulDiv_l74) begin
            divDone <= 1'b1;
            resReg <= combRes;
          end
        end
      end
    end
  end


endmodule

module FrontendBpu (
  input  wire [63:0]   io_fetchPc,
  output wire          io_predTaken,
  output wire [63:0]   io_predTgt,
  input  wire          io_updValid,
  input  wire [63:0]   io_updPc,
  input  wire          io_updTaken,
  input  wire [63:0]   io_updTgt,
  input  wire          io_rasPush,
  input  wire          io_rasPop,
  input  wire [63:0]   io_rasAddr,
  input  wire          clk,
  input  wire          resetn
);

  reg        [15:0]   _zz_hit;
  reg        [1:0]    _zz_io_predTaken;
  reg        [63:0]   _zz_io_predTgt;
  wire       [63:0]   _zz_io_predTgt_1;
  reg        [1:0]    _zz__zz_when_FrontendBpu_l42;
  reg        [1:0]    bht_0;
  reg        [1:0]    bht_1;
  reg        [1:0]    bht_2;
  reg        [1:0]    bht_3;
  reg        [1:0]    bht_4;
  reg        [1:0]    bht_5;
  reg        [1:0]    bht_6;
  reg        [1:0]    bht_7;
  reg        [1:0]    bht_8;
  reg        [1:0]    bht_9;
  reg        [1:0]    bht_10;
  reg        [1:0]    bht_11;
  reg        [1:0]    bht_12;
  reg        [1:0]    bht_13;
  reg        [1:0]    bht_14;
  reg        [1:0]    bht_15;
  reg        [15:0]   btbTag_0;
  reg        [15:0]   btbTag_1;
  reg        [15:0]   btbTag_2;
  reg        [15:0]   btbTag_3;
  reg        [15:0]   btbTag_4;
  reg        [15:0]   btbTag_5;
  reg        [15:0]   btbTag_6;
  reg        [15:0]   btbTag_7;
  reg        [15:0]   btbTag_8;
  reg        [15:0]   btbTag_9;
  reg        [15:0]   btbTag_10;
  reg        [15:0]   btbTag_11;
  reg        [15:0]   btbTag_12;
  reg        [15:0]   btbTag_13;
  reg        [15:0]   btbTag_14;
  reg        [15:0]   btbTag_15;
  reg        [63:0]   btbTgt_0;
  reg        [63:0]   btbTgt_1;
  reg        [63:0]   btbTgt_2;
  reg        [63:0]   btbTgt_3;
  reg        [63:0]   btbTgt_4;
  reg        [63:0]   btbTgt_5;
  reg        [63:0]   btbTgt_6;
  reg        [63:0]   btbTgt_7;
  reg        [63:0]   btbTgt_8;
  reg        [63:0]   btbTgt_9;
  reg        [63:0]   btbTgt_10;
  reg        [63:0]   btbTgt_11;
  reg        [63:0]   btbTgt_12;
  reg        [63:0]   btbTgt_13;
  reg        [63:0]   btbTgt_14;
  reg        [63:0]   btbTgt_15;
  reg        [3:0]    ghr;
  reg        [63:0]   ras_0;
  reg        [63:0]   ras_1;
  reg        [63:0]   ras_2;
  reg        [63:0]   ras_3;
  reg        [63:0]   ras_4;
  reg        [63:0]   ras_5;
  reg        [63:0]   ras_6;
  reg        [63:0]   ras_7;
  reg        [2:0]    rasPtr;
  wire       [3:0]    fIdx;
  wire       [15:0]   fTag;
  wire                hit;
  wire       [3:0]    uIdx;
  wire       [15:0]   _zz_1;
  wire       [15:0]   _zz_btbTag_0;
  wire       [15:0]   _zz_2;
  wire       [1:0]    _zz_when_FrontendBpu_l42;
  wire       [15:0]   _zz_3;
  wire                _zz_4;
  wire                _zz_5;
  wire                _zz_6;
  wire                _zz_7;
  wire                _zz_8;
  wire                _zz_9;
  wire                _zz_10;
  wire                _zz_11;
  wire                _zz_12;
  wire                _zz_13;
  wire                _zz_14;
  wire                _zz_15;
  wire                _zz_16;
  wire                _zz_17;
  wire                _zz_18;
  wire                _zz_19;
  wire                when_FrontendBpu_l42;
  wire       [1:0]    _zz_bht_0;
  wire                when_FrontendBpu_l43;
  wire       [1:0]    _zz_bht_0_1;
  wire       [7:0]    _zz_20;

  assign _zz_io_predTgt_1 = (io_fetchPc + 64'h0000000000000004);
  always @(*) begin
    case(fIdx)
      4'b0000 : begin
        _zz_hit = btbTag_0;
        _zz_io_predTaken = bht_0;
        _zz_io_predTgt = btbTgt_0;
      end
      4'b0001 : begin
        _zz_hit = btbTag_1;
        _zz_io_predTaken = bht_1;
        _zz_io_predTgt = btbTgt_1;
      end
      4'b0010 : begin
        _zz_hit = btbTag_2;
        _zz_io_predTaken = bht_2;
        _zz_io_predTgt = btbTgt_2;
      end
      4'b0011 : begin
        _zz_hit = btbTag_3;
        _zz_io_predTaken = bht_3;
        _zz_io_predTgt = btbTgt_3;
      end
      4'b0100 : begin
        _zz_hit = btbTag_4;
        _zz_io_predTaken = bht_4;
        _zz_io_predTgt = btbTgt_4;
      end
      4'b0101 : begin
        _zz_hit = btbTag_5;
        _zz_io_predTaken = bht_5;
        _zz_io_predTgt = btbTgt_5;
      end
      4'b0110 : begin
        _zz_hit = btbTag_6;
        _zz_io_predTaken = bht_6;
        _zz_io_predTgt = btbTgt_6;
      end
      4'b0111 : begin
        _zz_hit = btbTag_7;
        _zz_io_predTaken = bht_7;
        _zz_io_predTgt = btbTgt_7;
      end
      4'b1000 : begin
        _zz_hit = btbTag_8;
        _zz_io_predTaken = bht_8;
        _zz_io_predTgt = btbTgt_8;
      end
      4'b1001 : begin
        _zz_hit = btbTag_9;
        _zz_io_predTaken = bht_9;
        _zz_io_predTgt = btbTgt_9;
      end
      4'b1010 : begin
        _zz_hit = btbTag_10;
        _zz_io_predTaken = bht_10;
        _zz_io_predTgt = btbTgt_10;
      end
      4'b1011 : begin
        _zz_hit = btbTag_11;
        _zz_io_predTaken = bht_11;
        _zz_io_predTgt = btbTgt_11;
      end
      4'b1100 : begin
        _zz_hit = btbTag_12;
        _zz_io_predTaken = bht_12;
        _zz_io_predTgt = btbTgt_12;
      end
      4'b1101 : begin
        _zz_hit = btbTag_13;
        _zz_io_predTaken = bht_13;
        _zz_io_predTgt = btbTgt_13;
      end
      4'b1110 : begin
        _zz_hit = btbTag_14;
        _zz_io_predTaken = bht_14;
        _zz_io_predTgt = btbTgt_14;
      end
      default : begin
        _zz_hit = btbTag_15;
        _zz_io_predTaken = bht_15;
        _zz_io_predTgt = btbTgt_15;
      end
    endcase
  end

  always @(*) begin
    case(uIdx)
      4'b0000 : _zz__zz_when_FrontendBpu_l42 = bht_0;
      4'b0001 : _zz__zz_when_FrontendBpu_l42 = bht_1;
      4'b0010 : _zz__zz_when_FrontendBpu_l42 = bht_2;
      4'b0011 : _zz__zz_when_FrontendBpu_l42 = bht_3;
      4'b0100 : _zz__zz_when_FrontendBpu_l42 = bht_4;
      4'b0101 : _zz__zz_when_FrontendBpu_l42 = bht_5;
      4'b0110 : _zz__zz_when_FrontendBpu_l42 = bht_6;
      4'b0111 : _zz__zz_when_FrontendBpu_l42 = bht_7;
      4'b1000 : _zz__zz_when_FrontendBpu_l42 = bht_8;
      4'b1001 : _zz__zz_when_FrontendBpu_l42 = bht_9;
      4'b1010 : _zz__zz_when_FrontendBpu_l42 = bht_10;
      4'b1011 : _zz__zz_when_FrontendBpu_l42 = bht_11;
      4'b1100 : _zz__zz_when_FrontendBpu_l42 = bht_12;
      4'b1101 : _zz__zz_when_FrontendBpu_l42 = bht_13;
      4'b1110 : _zz__zz_when_FrontendBpu_l42 = bht_14;
      default : _zz__zz_when_FrontendBpu_l42 = bht_15;
    endcase
  end

  assign fIdx = (io_fetchPc[5 : 2] ^ ghr);
  assign fTag = io_fetchPc[21 : 6];
  assign hit = (_zz_hit == fTag);
  assign io_predTaken = (hit && _zz_io_predTaken[1]);
  assign io_predTgt = (hit ? _zz_io_predTgt : _zz_io_predTgt_1);
  assign uIdx = (io_updPc[5 : 2] ^ ghr);
  assign _zz_1 = ({15'd0,1'b1} <<< uIdx);
  assign _zz_btbTag_0 = io_updPc[21 : 6];
  assign _zz_2 = ({15'd0,1'b1} <<< uIdx);
  assign _zz_when_FrontendBpu_l42 = _zz__zz_when_FrontendBpu_l42;
  assign _zz_3 = ({15'd0,1'b1} <<< uIdx);
  assign _zz_4 = _zz_3[0];
  assign _zz_5 = _zz_3[1];
  assign _zz_6 = _zz_3[2];
  assign _zz_7 = _zz_3[3];
  assign _zz_8 = _zz_3[4];
  assign _zz_9 = _zz_3[5];
  assign _zz_10 = _zz_3[6];
  assign _zz_11 = _zz_3[7];
  assign _zz_12 = _zz_3[8];
  assign _zz_13 = _zz_3[9];
  assign _zz_14 = _zz_3[10];
  assign _zz_15 = _zz_3[11];
  assign _zz_16 = _zz_3[12];
  assign _zz_17 = _zz_3[13];
  assign _zz_18 = _zz_3[14];
  assign _zz_19 = _zz_3[15];
  assign when_FrontendBpu_l42 = (io_updTaken && (_zz_when_FrontendBpu_l42 != 2'b11));
  assign _zz_bht_0 = (_zz_when_FrontendBpu_l42 + 2'b01);
  assign when_FrontendBpu_l43 = ((! io_updTaken) && (_zz_when_FrontendBpu_l42 != 2'b00));
  assign _zz_bht_0_1 = (_zz_when_FrontendBpu_l42 - 2'b01);
  assign _zz_20 = ({7'd0,1'b1} <<< rasPtr);
  always @(posedge clk) begin
    if(!resetn) begin
      bht_0 <= 2'b01;
      bht_1 <= 2'b01;
      bht_2 <= 2'b01;
      bht_3 <= 2'b01;
      bht_4 <= 2'b01;
      bht_5 <= 2'b01;
      bht_6 <= 2'b01;
      bht_7 <= 2'b01;
      bht_8 <= 2'b01;
      bht_9 <= 2'b01;
      bht_10 <= 2'b01;
      bht_11 <= 2'b01;
      bht_12 <= 2'b01;
      bht_13 <= 2'b01;
      bht_14 <= 2'b01;
      bht_15 <= 2'b01;
      btbTag_0 <= 16'h0;
      btbTag_1 <= 16'h0;
      btbTag_2 <= 16'h0;
      btbTag_3 <= 16'h0;
      btbTag_4 <= 16'h0;
      btbTag_5 <= 16'h0;
      btbTag_6 <= 16'h0;
      btbTag_7 <= 16'h0;
      btbTag_8 <= 16'h0;
      btbTag_9 <= 16'h0;
      btbTag_10 <= 16'h0;
      btbTag_11 <= 16'h0;
      btbTag_12 <= 16'h0;
      btbTag_13 <= 16'h0;
      btbTag_14 <= 16'h0;
      btbTag_15 <= 16'h0;
      btbTgt_0 <= 64'h0;
      btbTgt_1 <= 64'h0;
      btbTgt_2 <= 64'h0;
      btbTgt_3 <= 64'h0;
      btbTgt_4 <= 64'h0;
      btbTgt_5 <= 64'h0;
      btbTgt_6 <= 64'h0;
      btbTgt_7 <= 64'h0;
      btbTgt_8 <= 64'h0;
      btbTgt_9 <= 64'h0;
      btbTgt_10 <= 64'h0;
      btbTgt_11 <= 64'h0;
      btbTgt_12 <= 64'h0;
      btbTgt_13 <= 64'h0;
      btbTgt_14 <= 64'h0;
      btbTgt_15 <= 64'h0;
      ghr <= 4'b0000;
      ras_0 <= 64'h0;
      ras_1 <= 64'h0;
      ras_2 <= 64'h0;
      ras_3 <= 64'h0;
      ras_4 <= 64'h0;
      ras_5 <= 64'h0;
      ras_6 <= 64'h0;
      ras_7 <= 64'h0;
      rasPtr <= 3'b000;
    end else begin
      if(io_updValid) begin
        ghr <= {ghr[2 : 0],io_updTaken};
        if(_zz_1[0]) begin
          btbTag_0 <= _zz_btbTag_0;
        end
        if(_zz_1[1]) begin
          btbTag_1 <= _zz_btbTag_0;
        end
        if(_zz_1[2]) begin
          btbTag_2 <= _zz_btbTag_0;
        end
        if(_zz_1[3]) begin
          btbTag_3 <= _zz_btbTag_0;
        end
        if(_zz_1[4]) begin
          btbTag_4 <= _zz_btbTag_0;
        end
        if(_zz_1[5]) begin
          btbTag_5 <= _zz_btbTag_0;
        end
        if(_zz_1[6]) begin
          btbTag_6 <= _zz_btbTag_0;
        end
        if(_zz_1[7]) begin
          btbTag_7 <= _zz_btbTag_0;
        end
        if(_zz_1[8]) begin
          btbTag_8 <= _zz_btbTag_0;
        end
        if(_zz_1[9]) begin
          btbTag_9 <= _zz_btbTag_0;
        end
        if(_zz_1[10]) begin
          btbTag_10 <= _zz_btbTag_0;
        end
        if(_zz_1[11]) begin
          btbTag_11 <= _zz_btbTag_0;
        end
        if(_zz_1[12]) begin
          btbTag_12 <= _zz_btbTag_0;
        end
        if(_zz_1[13]) begin
          btbTag_13 <= _zz_btbTag_0;
        end
        if(_zz_1[14]) begin
          btbTag_14 <= _zz_btbTag_0;
        end
        if(_zz_1[15]) begin
          btbTag_15 <= _zz_btbTag_0;
        end
        if(_zz_2[0]) begin
          btbTgt_0 <= io_updTgt;
        end
        if(_zz_2[1]) begin
          btbTgt_1 <= io_updTgt;
        end
        if(_zz_2[2]) begin
          btbTgt_2 <= io_updTgt;
        end
        if(_zz_2[3]) begin
          btbTgt_3 <= io_updTgt;
        end
        if(_zz_2[4]) begin
          btbTgt_4 <= io_updTgt;
        end
        if(_zz_2[5]) begin
          btbTgt_5 <= io_updTgt;
        end
        if(_zz_2[6]) begin
          btbTgt_6 <= io_updTgt;
        end
        if(_zz_2[7]) begin
          btbTgt_7 <= io_updTgt;
        end
        if(_zz_2[8]) begin
          btbTgt_8 <= io_updTgt;
        end
        if(_zz_2[9]) begin
          btbTgt_9 <= io_updTgt;
        end
        if(_zz_2[10]) begin
          btbTgt_10 <= io_updTgt;
        end
        if(_zz_2[11]) begin
          btbTgt_11 <= io_updTgt;
        end
        if(_zz_2[12]) begin
          btbTgt_12 <= io_updTgt;
        end
        if(_zz_2[13]) begin
          btbTgt_13 <= io_updTgt;
        end
        if(_zz_2[14]) begin
          btbTgt_14 <= io_updTgt;
        end
        if(_zz_2[15]) begin
          btbTgt_15 <= io_updTgt;
        end
        if(when_FrontendBpu_l42) begin
          if(_zz_4) begin
            bht_0 <= _zz_bht_0;
          end
          if(_zz_5) begin
            bht_1 <= _zz_bht_0;
          end
          if(_zz_6) begin
            bht_2 <= _zz_bht_0;
          end
          if(_zz_7) begin
            bht_3 <= _zz_bht_0;
          end
          if(_zz_8) begin
            bht_4 <= _zz_bht_0;
          end
          if(_zz_9) begin
            bht_5 <= _zz_bht_0;
          end
          if(_zz_10) begin
            bht_6 <= _zz_bht_0;
          end
          if(_zz_11) begin
            bht_7 <= _zz_bht_0;
          end
          if(_zz_12) begin
            bht_8 <= _zz_bht_0;
          end
          if(_zz_13) begin
            bht_9 <= _zz_bht_0;
          end
          if(_zz_14) begin
            bht_10 <= _zz_bht_0;
          end
          if(_zz_15) begin
            bht_11 <= _zz_bht_0;
          end
          if(_zz_16) begin
            bht_12 <= _zz_bht_0;
          end
          if(_zz_17) begin
            bht_13 <= _zz_bht_0;
          end
          if(_zz_18) begin
            bht_14 <= _zz_bht_0;
          end
          if(_zz_19) begin
            bht_15 <= _zz_bht_0;
          end
        end
        if(when_FrontendBpu_l43) begin
          if(_zz_4) begin
            bht_0 <= _zz_bht_0_1;
          end
          if(_zz_5) begin
            bht_1 <= _zz_bht_0_1;
          end
          if(_zz_6) begin
            bht_2 <= _zz_bht_0_1;
          end
          if(_zz_7) begin
            bht_3 <= _zz_bht_0_1;
          end
          if(_zz_8) begin
            bht_4 <= _zz_bht_0_1;
          end
          if(_zz_9) begin
            bht_5 <= _zz_bht_0_1;
          end
          if(_zz_10) begin
            bht_6 <= _zz_bht_0_1;
          end
          if(_zz_11) begin
            bht_7 <= _zz_bht_0_1;
          end
          if(_zz_12) begin
            bht_8 <= _zz_bht_0_1;
          end
          if(_zz_13) begin
            bht_9 <= _zz_bht_0_1;
          end
          if(_zz_14) begin
            bht_10 <= _zz_bht_0_1;
          end
          if(_zz_15) begin
            bht_11 <= _zz_bht_0_1;
          end
          if(_zz_16) begin
            bht_12 <= _zz_bht_0_1;
          end
          if(_zz_17) begin
            bht_13 <= _zz_bht_0_1;
          end
          if(_zz_18) begin
            bht_14 <= _zz_bht_0_1;
          end
          if(_zz_19) begin
            bht_15 <= _zz_bht_0_1;
          end
        end
      end
      if(io_rasPush) begin
        if(_zz_20[0]) begin
          ras_0 <= io_rasAddr;
        end
        if(_zz_20[1]) begin
          ras_1 <= io_rasAddr;
        end
        if(_zz_20[2]) begin
          ras_2 <= io_rasAddr;
        end
        if(_zz_20[3]) begin
          ras_3 <= io_rasAddr;
        end
        if(_zz_20[4]) begin
          ras_4 <= io_rasAddr;
        end
        if(_zz_20[5]) begin
          ras_5 <= io_rasAddr;
        end
        if(_zz_20[6]) begin
          ras_6 <= io_rasAddr;
        end
        if(_zz_20[7]) begin
          ras_7 <= io_rasAddr;
        end
        rasPtr <= (rasPtr + 3'b001);
      end else begin
        if(io_rasPop) begin
          rasPtr <= (rasPtr - 3'b001);
        end
      end
    end
  end


endmodule
