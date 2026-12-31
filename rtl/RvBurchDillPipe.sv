// Synthesizable 3-stage speculative RV64I+Branch+CSR/Trap pipeline (IF/ID -> EX -> WB)
// with WB->EX RAW forwarding, branch/trap redirect squash, and stall stuttering.
// Architectural GPRs: x0 hardwired 0, x1..x3 indexed via insn[8:7]/insn[16:15]/insn[21:20].
`timescale 1ns/1ps

module RvBurchDillPipe (
  input  wire        clk,
  input  wire        rst,
  input  wire        stall,
  input  wire        fetch_en,
  input  wire [31:0] imem_insn,
  output wire [63:0] dbg_fetch_pc,
  output wire        dbg_ex_valid,
  output wire        dbg_wb_valid
);
  reg [63:0] reg_1;
  reg [63:0] reg_2;
  reg [63:0] reg_3;
  reg [63:0] mtvec;
  reg [63:0] mepc;
  reg [63:0] mcause;

  // Stage WB (writeback buffer creating real RAW hazard with EX)
  reg        wb_valid;
  reg [1:0]  wb_rd;
  reg [63:0] wb_data;

  // Stage EX (speculatively fetched instruction)
  reg        ex_valid;
  reg [63:0] ex_pc;
  reg [31:0] ex_insn;
  reg [63:0] fetch_pc;

  // Decode EX instruction fields
  wire [6:0]  op    = ex_insn[6:0];
  wire [1:0]  rd    = ex_insn[8:7];
  wire [2:0]  f3    = ex_insn[14:12];
  wire [1:0]  rs1   = ex_insn[16:15];
  wire [1:0]  rs2   = ex_insn[21:20];
  wire [11:0] csr_a = ex_insn[31:20];
  wire [5:0]  sh6   = ex_insn[25:20];
  wire        sub_f = ex_insn[30];

  wire [63:0] imm_i = {{52{ex_insn[31]}}, ex_insn[31:20]};
  wire [63:0] imm_b = {{51{ex_insn[31]}}, ex_insn[31], ex_insn[7], ex_insn[30:25], ex_insn[11:8], 1'b0};
  wire [63:0] imm_u = {{32{ex_insn[31]}}, ex_insn[31:12], 12'd0};
  wire [63:0] imm_j = {{43{ex_insn[31]}}, ex_insn[31], ex_insn[19:12], ex_insn[20], ex_insn[30:21], 1'b0};

  // Architectural register file read
  wire [63:0] rf_v1 = (rs1 == 2'd1) ? reg_1 :
                      (rs1 == 2'd2) ? reg_2 :
                      (rs1 == 2'd3) ? reg_3 : 64'd0;
  wire [63:0] rf_v2 = (rs2 == 2'd1) ? reg_1 :
                      (rs2 == 2'd2) ? reg_2 :
                      (rs2 == 2'd3) ? reg_3 : 64'd0;

  // WB -> EX RAW forwarding bypass muxes
  wire        fwd1  = wb_valid && (wb_rd != 2'd0) && (wb_rd == rs1);
  wire        fwd2  = wb_valid && (wb_rd != 2'd0) && (wb_rd == rs2);
  wire [63:0] ex_v1 = fwd1 ? wb_data : rf_v1;
  wire [63:0] ex_v2 = fwd2 ? wb_data : rf_v2;

  wire [63:0] ex_pc4 = ex_pc + 64'd4;

  // CSR read
  wire [63:0] csr_old = (csr_a == 12'h305) ? mtvec :
                        (csr_a == 12'h341) ? mepc :
                        (csr_a == 12'h342) ? mcause : 64'd0;
  wire [63:0] csr_new = (f3 == 3'd1) ? ex_v1 :
                        (f3 == 3'd2) ? (csr_old | ex_v1) :
                        (f3 == 3'd3) ? (csr_old & ~ex_v1) : csr_old;

  // Branch condition
  wire br_taken = (f3 == 3'd0) ? (ex_v1 == ex_v2) :
                  (f3 == 3'd1) ? (ex_v1 != ex_v2) :
                  (f3 == 3'd4) ? ($signed(ex_v1) < $signed(ex_v2)) :
                  (f3 == 3'd5) ? ($signed(ex_v2) <= $signed(ex_v1)) :
                  (f3 == 3'd6) ? (ex_v1 < ex_v2) :
                  (f3 == 3'd7) ? (ex_v2 <= ex_v1) : 1'b0;

  // Self-determined signed SRA wires (avoid IEEE-1800 unsigned ternary coercion)
  wire [5:0]         sh_r    = ex_v2[5:0];
  wire signed [63:0] opi_sra = $signed(ex_v1) >>> sh6;
  wire signed [63:0] op_sra  = $signed(ex_v1) >>> sh_r;

  // OP-IMM ALU
  wire [63:0] opi_res = (f3 == 3'd0) ? (ex_v1 + imm_i) :
                        (f3 == 3'd2) ? (($signed(ex_v1) < $signed(imm_i)) ? 64'd1 : 64'd0) :
                        (f3 == 3'd3) ? ((ex_v1 < imm_i) ? 64'd1 : 64'd0) :
                        (f3 == 3'd4) ? (ex_v1 ^ imm_i) :
                        (f3 == 3'd6) ? (ex_v1 | imm_i) :
                        (f3 == 3'd7) ? (ex_v1 & imm_i) :
                        (f3 == 3'd1) ? (ex_v1 << sh6) :
                        ((f3 == 3'd5) && sub_f) ? opi_sra :
                        (ex_v1 >> sh6);

  // OP ALU
  wire [63:0] op_res = (f3 == 3'd0) ? (sub_f ? (ex_v1 - ex_v2) : (ex_v1 + ex_v2)) :
                       (f3 == 3'd1) ? (ex_v1 << sh_r) :
                       (f3 == 3'd2) ? (($signed(ex_v1) < $signed(ex_v2)) ? 64'd1 : 64'd0) :
                       (f3 == 3'd3) ? ((ex_v1 < ex_v2) ? 64'd1 : 64'd0) :
                       (f3 == 3'd4) ? (ex_v1 ^ ex_v2) :
                       (f3 == 3'd5) ? (sub_f ? op_sra : (ex_v1 >> sh_r)) :
                       (f3 == 3'd6) ? (ex_v1 | ex_v2) :
                       (ex_v1 & ex_v2);

  // Instruction decode outputs
  wire is_lui    = (op == 7'h37);
  wire is_auipc  = (op == 7'h17);
  wire is_jal    = (op == 7'h6f);
  wire is_jalr   = (op == 7'h67);
  wire is_branch = (op == 7'h63);
  wire is_opi    = (op == 7'h13);
  wire is_op     = (op == 7'h33);
  wire is_sys    = (op == 7'h73);
  wire is_ecall  = is_sys && (f3 == 3'd0) && (ex_insn == 32'h00000073);
  wire is_mret   = is_sys && (f3 == 3'd0) && (ex_insn == 32'h30200073);
  wire is_csrr   = is_sys && (f3 != 3'd0);

  wire        ex_wb_en = is_lui || is_auipc || is_jal || is_jalr || is_opi || is_op || is_csrr;
  wire [63:0] ex_wdata = is_lui   ? imm_u :
                         is_auipc ? (ex_pc + imm_u) :
                         (is_jal || is_jalr) ? ex_pc4 :
                         is_opi   ? opi_res :
                         is_op    ? op_res :
                         is_csrr  ? csr_old : 64'd0;

  wire [63:0] ex_next_pc = is_jal   ? (ex_pc + imm_j) :
                           is_jalr  ? ((ex_v1 + imm_i) & ~64'd1) :
                           (is_branch && br_taken) ? (ex_pc + imm_b) :
                           is_ecall ? (mtvec & ~64'd3) :
                           is_mret  ? mepc :
                           ex_pc4;

  wire redirect = (ex_next_pc != ex_pc4);

  always @(posedge clk) begin
    if (rst) begin
      reg_1    <= 64'd0;
      reg_2    <= 64'd0;
      reg_3    <= 64'd0;
      mtvec    <= 64'd0;
      mepc     <= 64'd0;
      mcause   <= 64'd0;
      wb_valid <= 1'b0;
      wb_rd    <= 2'd0;
      wb_data  <= 64'd0;
      ex_valid <= 1'b0;
      ex_pc    <= 64'd0;
      ex_insn  <= 32'h00000013;
      fetch_pc <= 64'd0;
    end else if (!stall) begin
      // WB stage retires into architectural GPRs
      if (wb_valid) begin
        if (wb_rd == 2'd1) reg_1 <= wb_data;
        if (wb_rd == 2'd2) reg_2 <= wb_data;
        if (wb_rd == 2'd3) reg_3 <= wb_data;
      end

      if (ex_valid) begin
        // EX pushes into WB buffer
        wb_valid <= ex_wb_en;
        wb_rd    <= rd;
        wb_data  <= ex_wdata;

        // CSR / Trap immediate state updates
        if (is_ecall) begin
          mepc   <= ex_pc;
          mcause <= 64'd11;
        end else if (is_csrr) begin
          if (csr_a == 12'h305) mtvec  <= csr_new;
          if (csr_a == 12'h341) mepc   <= csr_new;
          if (csr_a == 12'h342) mcause <= csr_new;
        end

        // Branch/Jump/Trap redirect squashes incoming fetch
        if (redirect) begin
          ex_valid <= 1'b0;
          fetch_pc <= ex_next_pc;
        end else if (fetch_en) begin
          ex_valid <= 1'b1;
          ex_pc    <= fetch_pc;
          ex_insn  <= imem_insn;
          fetch_pc <= fetch_pc + 64'd4;
        end else begin
          ex_valid <= 1'b0;
        end
      end else begin
        wb_valid <= 1'b0;
        if (fetch_en) begin
          ex_valid <= 1'b1;
          ex_pc    <= fetch_pc;
          ex_insn  <= imem_insn;
          fetch_pc <= fetch_pc + 64'd4;
        end else begin
          ex_valid <= 1'b0;
        end
      end
    end
  end

  assign dbg_fetch_pc = fetch_pc;
  assign dbg_ex_valid = ex_valid;
  assign dbg_wb_valid = wb_valid;
endmodule
