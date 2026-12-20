module rvcore_superset_sva (
  input logic        clk,
  input logic [63:0] secret_a,
  input logic [63:0] secret_b,
  input logic [63:0] divisor_a,
  input logic [63:0] divisor_b,
  input logic        start,
  input logic        is_ss_pop,
  input logic [63:0] ra_exp,
  input logic [63:0] ra_shadow,
  input logic [38:0] err_inj,
  input logic        bus_pending,
  input logic        bus_rsp
);
  logic rst = 1'b0;
  always @(posedge clk) rst <= 1'b1;

  // 2-copy Zkt constant-time miter: identical op/start, completely arbitrary secret operands!
  logic busy_a, done_a, busy_b, done_b;
  logic [63:0] res_a, res_b;
  logic cfi_trap_a, cfi_trap_b, ecc_ce_a, ecc_ue_a, wd_a;
  logic [5:0] cfi_cause_a;
  logic [3:0] qos_a;
  logic [63:0] mi_a, mc_a;
  logic [3:0] th_a;

  // Constrain single-bit ECC injection for 1-bit check
  wire [5:0] inj_pop = err_inj[0] + err_inj[1] + err_inj[2] + err_inj[3] + err_inj[4] + err_inj[5];

  RvSupersetCore copy_a (
    .clk(clk), .resetn(rst),
    .io_exStart(start), .io_exOp(5'd9), .io_exA(secret_a), .io_exB(divisor_a), .io_zktMode(1'b1),
    .io_exBusy(busy_a), .io_exDone(done_a), .io_exResult(res_a),
    .io_fetchPc(64'h8000_0000), .io_updValid(1'b0), .io_updPc(64'd0), .io_updTaken(1'b0), .io_updTgt(64'd0),
    .io_cfiCheckValid(1'b1), .io_isSsPopChk(is_ss_pop), .io_isIndCall(1'b0), .io_isLpad(1'b0),
    .io_raExpected(ra_exp), .io_raShadowTop(ra_shadow),
    .io_cfiTrap(cfi_trap_a), .io_cfiCause(cfi_cause_a),
    .io_custValid(1'b0), .io_custOpcode(7'd0),
    .io_errInject(err_inj), .io_eccCe(ecc_ce_a), .io_eccUe(ecc_ue_a),
    .io_busPending(bus_pending), .io_busRsp(bus_rsp), .io_busTimeout(wd_a),
    .io_qosOut(qos_a), .io_minstret(mi_a), .io_mcycle(mc_a), .io_traceHead(th_a)
  );

  RvSupersetCore copy_b (
    .clk(clk), .resetn(rst),
    .io_exStart(start), .io_exOp(5'd9), .io_exA(secret_b), .io_exB(divisor_b), .io_zktMode(1'b1),
    .io_exBusy(busy_b), .io_exDone(done_b), .io_exResult(res_b),
    .io_fetchPc(64'h8000_0000), .io_updValid(1'b0), .io_updPc(64'd0), .io_updTaken(1'b0), .io_updTgt(64'd0),
    .io_cfiCheckValid(1'b0), .io_isSsPopChk(1'b0), .io_isIndCall(1'b0), .io_isLpad(1'b0),
    .io_raExpected(64'd0), .io_raShadowTop(64'd0),
    .io_cfiTrap(cfi_trap_b),
    .io_custValid(1'b0), .io_custOpcode(7'd0),
    .io_errInject(39'd0),
    .io_busPending(1'b0), .io_busRsp(1'b0)
  );

  always @(posedge clk) begin
    if (rst) begin
      // 1. Zkt constant-time execution: secret operands CANNOT alter busy/done timing!
      p_zkt_const_time_busy: assert (busy_a == busy_b);
      p_zkt_const_time_done: assert (done_a == done_b);
      // 2. Zicfiss hardware shadow-stack CFI trap guarantee (cause == 18)!
      if (is_ss_pop && (ra_exp != ra_shadow)) begin
        p_zicfiss_trap:  assert (cfi_trap_a == 1'b1);
        p_zicfiss_cause: assert (cfi_cause_a == 6'd18);
      end
      // 3. SECDED mutual exclusion (never simultaneously assert CE and UE)
      p_ecc_mutex: assert (!(ecc_ce_a && ecc_ue_a));
    end
  end
endmodule
