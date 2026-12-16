`timescale 1ns/1ps
module tb_sbi_smode;
  reg clk = 1'b0;
  reg rst_n = 1'b0;
  always #5 clk = ~clk;

  wire        imem_valid;
  wire [68:0] imem_req;
  wire        dmem_valid;
  wire [68:0] dmem_req;

  reg [31:0] mem [0:65535];
  reg [63:0] mtime = 64'd0;
  reg [63:0] mtimecmp = 64'hFFFF_FFFF_FFFF_FFFF;
  wire       irq_mtip = (mtime >= mtimecmp);

  reg [1023:0] hex_path;
  integer cyc = 0;
  localparam integer MAX_CYC = 2500000;

  wire [31:0] i_addr = imem_req[68:37];
  wire [31:0] d_addr = dmem_req[68:37];
  wire        d_wr   = dmem_req[36];
  wire [31:0] d_wd   = dmem_req[35:4];
  wire [3:0]  d_strb = dmem_req[3:0];

  wire i_inram = (i_addr[31:18] == 14'h2000);
  wire d_inram = (d_addr[31:18] == 14'h2000);

  wire        imem_resp_v = rst_n && imem_valid;
  wire [31:0] imem_rdata  = i_inram ? mem[i_addr[17:2]] : 32'd0;
  wire [32:0] imem_resp_x = { imem_rdata, 1'b0 };

  wire        dmem_resp_v = rst_n && dmem_valid;
  reg  [31:0] dmem_rdata;
  always @(*) begin
    if (d_inram) begin
      dmem_rdata = mem[d_addr[17:2]];
    end else begin
      case ({d_addr[31:2], 2'b00})
        32'h02004000: dmem_rdata = mtimecmp[31:0];
        32'h02004004: dmem_rdata = mtimecmp[63:32];
        32'h0200BFF8: dmem_rdata = mtime[31:0];
        32'h0200BFFC: dmem_rdata = mtime[63:32];
        default:      dmem_rdata = 32'd0;
      endcase
    end
  end
  wire [32:0] dmem_resp_x = { dmem_rdata, 1'b0 };

  mkRvcoreSmodeTop dut (
    .clk(clk),
    .rst_n(rst_n),
    .imem_valid(imem_valid),
    .imem_req(imem_req),
    .imem_ready_r(1'b1),
    .imem_resp_v(imem_resp_v),
    .imem_resp_x(imem_resp_x),
    .dmem_valid(dmem_valid),
    .dmem_req(dmem_req),
    .dmem_ready_r(1'b1),
    .dmem_resp_v(dmem_resp_v),
    .dmem_resp_x(dmem_resp_x),
    .irq_msip(1'b0),
    .irq_mtip(irq_mtip),
    .irq_meip(1'b0),
    .irq_ssip_set(1'b0),
    .pins_hartid(32'd0),
    .pins_halt(1'b0),
    .imsic_sel(),
    .imsic_rdata_v(32'd0),
    .EN_imsic_rdata(1'b0),
    .imsic_wr(),
    .imsic_wdata(),
    .imsic_topei_v(32'd0),
    .EN_imsic_topei(1'b0),
    .imsic_claim(),
    .rvfi_valid(), .rvfi_order(), .rvfi_insn(), .rvfi_trap(), .rvfi_halt(),
    .rvfi_intr(), .rvfi_mode(), .rvfi_ixl(), .rvfi_rs1_addr(), .rvfi_rs2_addr(),
    .rvfi_rs1_rdata(), .rvfi_rs2_rdata(), .rvfi_rd_addr(), .rvfi_rd_wdata(),
    .rvfi_pc_rdata(), .rvfi_pc_wdata(), .rvfi_mem_addr(), .rvfi_mem_rmask(),
    .rvfi_mem_wmask(), .rvfi_mem_rdata(), .rvfi_mem_wdata()
  );

  always @(posedge clk) begin
    cyc <= cyc + 1;
    if (rst_n) mtime <= mtime + 64'd1;

    if (rst_n && dmem_valid && d_wr) begin
      if (d_inram) begin
        if (d_strb[0]) mem[d_addr[17:2]][7:0]   <= d_wd[7:0];
        if (d_strb[1]) mem[d_addr[17:2]][15:8]  <= d_wd[15:8];
        if (d_strb[2]) mem[d_addr[17:2]][23:16] <= d_wd[23:16];
        if (d_strb[3]) mem[d_addr[17:2]][31:24] <= d_wd[31:24];
      end else begin
        case ({d_addr[31:2], 2'b00})
          32'h02004000: mtimecmp[31:0]  <= d_wd;
          32'h02004004: mtimecmp[63:32] <= d_wd;
          32'h10000000: begin
            $write("%c", d_wd[7:0]);
            $fflush();
          end
          32'h10000004: begin
            $display("SIM_EXIT");
            $finish;
          end
          default: ;
        endcase
      end
    end

    if (cyc >= MAX_CYC) begin
      $display("TIMEOUT cyc=%0d ia=%h", cyc, i_addr);
      $fatal(1);
    end
  end

  initial begin
    if (!$value$plusargs("hex=%s", hex_path)) begin
      $display("Missing +hex=");
      $fatal(1);
    end
    $readmemh(hex_path, mem);
    repeat (8) @(posedge clk);
    rst_n = 1'b1;
  end
endmodule
