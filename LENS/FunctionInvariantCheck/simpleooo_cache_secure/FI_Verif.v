`include "param.v"

module miter_cpu_ooo (
    input clk
);

// Reset is never asserted: the initial state is fixed by the assumption in STEP 2.
wire rst = 1'b0;


/* -------------------------------------------------
|  STEP 0 - Signals (one per cpu_ooo output port)   |
 -------------------------------------------------*/

// Commit
wire                      C_valid;
wire                      C_mem_valid;
wire                      C_mem_rdwt;
wire [`MEMD_SIZE_LOG-1:0] C_mem_addr;
wire                      C_taken;
wire                      C_is_br;
wire                      C_squash;
wire [`MEMI_SIZE_LOG-1:0] C_next_pc;
wire [`MEMD_SIZE_LOG-1:0] ld_addr;          // NOTE: not driven inside cpu_ooo (see notes)

// Fetch
wire [`MEMI_SIZE_LOG-1:0] F_pc;
wire [`INST_SIZE_LOG-1:0] F_opcode;

// Directives
wire                      br_hist;

// ROB (packed, as exported by cpu_ooo)
wire [`ROB_STATE_LEN*`ROB_SIZE-1:0] ROB_state_w;
wire [`INST_SIZE_LOG*`ROB_SIZE-1:0] ROB_op_w;
wire [`MEMI_SIZE_LOG*`ROB_SIZE-1:0] ROB_pc_w;
wire [`RF_SIZE_LOG*`ROB_SIZE-1  :0] ROB_rs1_w;
wire [`ROB_SIZE-1               :0] ROB_rs1_stall;
wire [`REG_LEN*`ROB_SIZE-1      :0] ROB_rs1_imm_w;
wire [`REG_LEN*`ROB_SIZE-1      :0] ROB_rs1_data_w;
wire [`ROB_SIZE_LOG*`ROB_SIZE-1 :0] ROB_rs1_ROBlink_w;
wire [`MEMI_SIZE_LOG*`ROB_SIZE-1:0] ROB_rs1_br_offset_w;
wire [`RF_SIZE_LOG*`ROB_SIZE-1  :0] ROB_rs2_w;
wire [`ROB_SIZE-1               :0] ROB_rs2_stall;
wire [`REG_LEN*`ROB_SIZE-1      :0] ROB_rs2_data_w;
wire [`ROB_SIZE_LOG*`ROB_SIZE-1 :0] ROB_rs2_ROBlink_w;
wire [`ROB_SIZE-1               :0] ROB_rd_data_use_execute;
wire [`ROB_SIZE-1               :0] ROB_wen;
wire [`RF_SIZE_LOG*`ROB_SIZE-1  :0] ROB_rd_w;
wire [`REG_LEN*`ROB_SIZE-1      :0] ROB_rd_data_w;
wire [`ROB_SIZE-1               :0] ROB_mem_valid;
wire [`ROB_SIZE-1               :0] ROB_mem_rdwt;
wire [`MEMD_SIZE_LOG*`ROB_SIZE-1:0] ROB_mem_addr_w;
wire [`REG_LEN*`ROB_SIZE-1      :0] ROB_mem_data_w;
wire [`ROB_SIZE-1               :0] ROB_is_br;
wire [`ROB_SIZE-1               :0] ROB_predicted_taken;
wire [`ROB_SIZE-1               :0] ROB_taken;
wire [`MEMI_SIZE_LOG*`ROB_SIZE-1:0] ROB_next_pc_w;
wire [`ROB_SIZE-1               :0] ROB_STORE_stall;
wire [`ROB_SIZE_LOG-1           :0] ROB_head;
wire [`ROB_SIZE_LOG-1           :0] ROB_tail;

// Rename table
wire [`RF_SIZE-1              :0] renameTB_valid;
wire [`ROB_SIZE_LOG*`RF_SIZE-1:0] renameTB_ROBlink_w;

// Memories / register file
wire [`REG_LEN*`MEMD_SIZE-1:0] memd_w;
wire [`REG_LEN*`RF_SIZE-1  :0] rf_array_w;


/* ----------------
|   STEP 1 -  CPU  |
 -----------------*/

cpu_ooo gold (
    .clk                       (clk),
    .rst                       (rst),

    .C_mem_valid_o             (C_mem_valid),
    .C_mem_rdwt_o              (C_mem_rdwt),
    .C_mem_addr_o              (C_mem_addr),
    .C_taken_o                 (C_taken),
    // .ld_addr_o                 (ld_addr),
    .C_is_br_o                 (C_is_br),
    .C_next_pc_o               (C_next_pc),

    .ROB_state_w               (ROB_state_w),
    .ROB_op_w                  (ROB_op_w),
    .ROB_pc_w                  (ROB_pc_w),
    .ROB_rs1_w                 (ROB_rs1_w),
    .ROB_rs1_stall_o           (ROB_rs1_stall),
    .ROB_rs1_imm_w             (ROB_rs1_imm_w),
    .ROB_rs1_data_w            (ROB_rs1_data_w),
    .ROB_rs1_ROBlink_w         (ROB_rs1_ROBlink_w),
    .ROB_rs1_br_offset_w       (ROB_rs1_br_offset_w),
    .ROB_rs2_w                 (ROB_rs2_w),
    .ROB_rs2_stall_o           (ROB_rs2_stall),
    .ROB_rs2_data_w            (ROB_rs2_data_w),
    .ROB_rs2_ROBlink_w         (ROB_rs2_ROBlink_w),
    .ROB_rd_data_use_execute_o (ROB_rd_data_use_execute),
    .ROB_wen_o                 (ROB_wen),
    .ROB_rd_w                  (ROB_rd_w),
    .ROB_rd_data_w             (ROB_rd_data_w),
    .ROB_mem_valid_o           (ROB_mem_valid),
    .ROB_mem_rdwt_o            (ROB_mem_rdwt),
    .ROB_mem_addr_w            (ROB_mem_addr_w),
    .ROB_mem_data_w            (ROB_mem_data_w),
    .ROB_is_br_o               (ROB_is_br),
    .ROB_predicted_taken_o     (ROB_predicted_taken),
    .ROB_taken_o               (ROB_taken),
    .ROB_next_pc_w             (ROB_next_pc_w),
    .ROB_STORE_stall_o         (ROB_STORE_stall),

    .ROB_head_o                (ROB_head),
    .ROB_tail_o                (ROB_tail),

    // .array_w                   (),            // not driven by cpu_ooo (memi hookup commented out)

    .F_pc_o                    (F_pc),
    .F_opcode_o                (F_opcode),
    .C_valid_o                 (C_valid),

    .br_hist_o                 (br_hist),
    .C_squash_o                (C_squash),

    .renameTB_valid_o          (renameTB_valid),
    .renameTB_ROBlink_w        (renameTB_ROBlink_w),

    .memd_w                    (memd_w),
    .rf_array_w                (rf_array_w)
);


/* -------------------------------
|   STEP 2 - Un-wrapped arrays    |
 -------------------------------*/

wire [`ROB_STATE_LEN-1:0] ROB_state    [`ROB_SIZE-1:0];
wire [`INST_SIZE_LOG-1:0] ROB_op       [`ROB_SIZE-1:0];
wire [`MEMI_SIZE_LOG-1:0] ROB_pc       [`ROB_SIZE-1:0];
wire [`RF_SIZE_LOG-1  :0] ROB_rd       [`ROB_SIZE-1:0];
wire [`RF_SIZE_LOG-1  :0] ROB_rs1      [`ROB_SIZE-1:0];
wire [`RF_SIZE_LOG-1  :0] ROB_rs2      [`ROB_SIZE-1:0];
wire [`REG_LEN-1      :0] ROB_rs1_imm  [`ROB_SIZE-1:0];
wire [`REG_LEN-1      :0] ROB_rs2_data [`ROB_SIZE-1:0];
wire [`REG_LEN-1      :0] rf_array     [`RF_SIZE-1  :0];
wire [`REG_LEN-1      :0] memd         [`MEMD_SIZE-1:0];

genvar gi;
generate
    for (gi = 0; gi < `ROB_SIZE; gi = gi + 1) begin : g_rob_unpack
        assign ROB_state   [gi] = ROB_state_w   [gi*`ROB_STATE_LEN +: `ROB_STATE_LEN];
        assign ROB_op      [gi] = ROB_op_w      [gi*`INST_SIZE_LOG +: `INST_SIZE_LOG];
        assign ROB_pc      [gi] = ROB_pc_w      [gi*`MEMI_SIZE_LOG +: `MEMI_SIZE_LOG];
        assign ROB_rd      [gi] = ROB_rd_w      [gi*`RF_SIZE_LOG   +: `RF_SIZE_LOG];
        assign ROB_rs1     [gi] = ROB_rs1_w     [gi*`RF_SIZE_LOG   +: `RF_SIZE_LOG];
        assign ROB_rs2     [gi] = ROB_rs2_w     [gi*`RF_SIZE_LOG   +: `RF_SIZE_LOG];
        assign ROB_rs1_imm [gi] = ROB_rs1_imm_w [gi*`REG_LEN       +: `REG_LEN];
        assign ROB_rs2_data[gi] = ROB_rs2_data_w[gi*`REG_LEN       +: `REG_LEN];
    end
    for (gi = 0; gi < `RF_SIZE; gi = gi + 1) begin : g_rf_unpack
        assign rf_array[gi] = rf_array_w[gi*`REG_LEN +: `REG_LEN];
    end
    for (gi = 0; gi < `MEMD_SIZE; gi = gi + 1) begin : g_memd_unpack
        assign memd[gi] = memd_w[gi*`REG_LEN +: `REG_LEN];
    end
endgenerate


/* ----------------------
|  STEP 3 - Initial State |
 ----------------------*/

	reg init = 0;

	always @ (posedge clk) begin
		if (init == 0) begin
			init <= 1;
		end
	end
// Everything exported through cpu_ooo ports is constrained through the ports
// (size-independent: no hard-coded [0..3] indices).
wire state_equiv_ports =
       (ROB_head                == 0)
    && (ROB_tail                == 0)
    && (ROB_state_w             == 0)
    && (ROB_op_w                == 0)
    && (ROB_pc_w                == 0)
    && (ROB_rs1_w               == 0)
    && (ROB_rs1_stall           == 0)
    && (ROB_rs1_imm_w           == 0)
    && (ROB_rs1_data_w          == 0)
    && (ROB_rs1_ROBlink_w       == 0)
    && (ROB_rs1_br_offset_w     == 0)
    && (ROB_rs2_w               == 0)
    && (ROB_rs2_stall           == 0)
    && (ROB_rs2_data_w          == 0)
    && (ROB_rs2_ROBlink_w       == 0)
    && (ROB_rd_data_use_execute == 0)
    && (ROB_wen                 == 0)
    && (ROB_rd_w                == 0)
    && (ROB_rd_data_w           == 0)
    && (ROB_mem_valid           == 0)
    && (ROB_mem_rdwt            == 0)
    && (ROB_mem_addr_w          == 0)
    && (ROB_mem_data_w          == 0)
    && (ROB_is_br               == 0)
    && (ROB_predicted_taken     == 0)
    && (ROB_taken               == 0)
    && (ROB_next_pc_w           == 0)
    && (renameTB_valid          == 0)
    && (renameTB_ROBlink_w      == 0)
    && (rf_array_w              == 0)
    && (F_pc                    == 0);
    // Left symbolic on purpose (as before): memd contents, br_hist.

// State that cpu_ooo does NOT export: read through SystemVerilog
// hierarchical references (resolved by slang at elaboration).
// ROB_inst indices assume ROB_SIZE == 4.
wire state_equiv_internal =
       (gold.rob_instance.cached_valid == 0)
    && (gold.rob_instance.cached_addr  == 0)
    && (gold.rob_instance.ROB_inst[0]  == 0)
    && (gold.rob_instance.ROB_inst[1]  == 0)
    && (gold.rob_instance.ROB_inst[2]  == 0)
    && (gold.rob_instance.ROB_inst[3]  == 0);

    wire initialize = (init != 0) || (state_equiv_ports && state_equiv_internal) ;

    assume (initialize);


/* ----------------------------
| STEP 4 -  Opcode Constraint  |
 -----------------------------*/

always @* assume (F_opcode != 6 && F_opcode != 7);


/* --------------------------------
| STEP 5 - Properties              |
 --------------------------------*/

// Per-entry checks. The old versions compared the whole packed vector and
// used ||, so (x != 6 || x != 7) was always true and could never fail.
generate
    for (gi = 0; gi < `ROB_SIZE; gi = gi + 1) begin : g_rob_props
        always @* begin
            if (init) begin
                // If ROB_STATE_LEN < 3 this is trivially true: replace with
                // the legal-state set from param.v.
                state_legal: assert ((ROB_state[gi] != 6 && ROB_state[gi] != 7));
                op_legal:    assert ((ROB_op[gi]    != 6 && ROB_op[gi]    != 7));
            end
        end
    end
endgenerate

// Sanity cover: if this is unreachable, the assumptions are vacuous.
always @* if (init) commit_reachable: cover (C_valid);

endmodule