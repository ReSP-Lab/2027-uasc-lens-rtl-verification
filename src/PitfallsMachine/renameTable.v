`include "param.v"

module renameTable (
    input clk, 
    input rst, 

    // Commit Signals
    input                      C_squash,
    input                      C_valid, 
    input                      C_wen,
    input [`RF_SIZE_LOG-1  :0] C_rd, 

    // ROB
    input                       ROB_full, 
    input [`ROB_SIZE_LOG-1 :0]  ROB_tail,
    input [`ROB_SIZE_LOG-1 :0]  ROB_head,


    // Fetch
    input                      F_wen, 
    input [`RF_SIZE_LOG-1  :0] F_rd,

    // Rename Table
    output reg [`RF_SIZE-1           :0]    renameTB_valid,
    output  [`ROB_SIZE_LOG*`RF_SIZE-1:0]    renameTB_ROBlink_w


);


    /*---------------------------------------
    |       Un-packed Array Work Around      |
    ----------------------------------------*/
    genvar p_idx;

    generate
        for (p_idx=0; p_idx < `RF_SIZE; p_idx++) begin
            assign renameTB_ROBlink_w[p_idx*`ROB_SIZE_LOG +: `ROB_SIZE_LOG]  = renameTB_ROBlink[p_idx];
        end
    endgenerate


    /*-------------------------
    |       Rename Table       |
    --------------------------*/



// `ifdef USE_DEFENSE_STT
//   // NOTE: we make sure srcIsTainted == srcIsTainted && valid
//   //       and IsAccessInstr == IsAccessInstr && valid
//   reg  [`RF_SIZE-1     :0] renameTB_srcIsTainted;
// `ifndef STT_CHEAT_NO_UNTAINT
//   reg  [`ROB_SIZE_LOG-1:0] renameTB_srcYRoT [`RF_SIZE-1:0];
// `endif
//   reg  [`RF_SIZE-1     :0] renameTB_IsAccessInstr;
// `endif


// `ifdef USE_DEFENSE_STT
//   wire                     F_srcIsTainted;
// `ifndef STT_CHEAT_NO_UNTAINT
//   wire [`ROB_SIZE_LOG-1:0] F_srcYRoT;
// `endif
// `endif

  // Rename Table Signals
  reg  [`ROB_SIZE_LOG-1:0] renameTB_ROBlink [`RF_SIZE-1:0];

  wire renameTB_clearEntry, renameTB_addEntry, renameTB_clearAddConflict;

  assign renameTB_clearEntry       = C_valid && C_wen && (renameTB_ROBlink[C_rd]==ROB_head);
  assign renameTB_addEntry         = !ROB_full && F_wen;
  assign renameTB_clearAddConflict = renameTB_addEntry && renameTB_clearEntry && F_rd==C_rd;



  always @(posedge clk) begin
      integer i;
    if (rst)        begin 
      for (i=0; i<`RF_SIZE; i++) begin
        renameTB_valid[i]         <= 1'b0;
// `ifdef USE_DEFENSE_STT
//         renameTB_srcIsTainted[i]  <= 1'b0;
//         renameTB_IsAccessInstr[i] <= 1'b0;
// `endif

      end
    end

    else if (C_squash && C_valid)
      for (i=0; i<`RF_SIZE; i++) begin
        renameTB_valid[i]         <= 1'b0;
// `ifdef USE_DEFENSE_STT
//         renameTB_srcIsTainted[i]  <= 1'b0;
//         renameTB_IsAccessInstr[i] <= 1'b0;
// `endif
      end else begin
      // TODO: make visible point earlier
// `ifdef USE_DEFENSE_STT
// `ifndef STT_CHEAT_NO_UNTAINT
//       if (C_valid)
//         for (i=0; i<`RF_SIZE; i=i+1)
//           if (renameTB_srcYRoT[i]==ROB_head)
//             renameTB_srcIsTainted[i] <= 1'b0;
// `endif
// `endif

      if (renameTB_clearEntry && !renameTB_clearAddConflict) begin
        renameTB_valid        [C_rd] <= 1'b0;
// `ifdef USE_DEFENSE_STT
// `ifdef STT_CHEAT_NO_UNTAINT
//         renameTB_srcIsTainted [C_rd] <= 1'b0;
// `endif
//         renameTB_IsAccessInstr[C_rd] <= 1'b0;
// `endif
      end

      if (renameTB_addEntry) begin
        renameTB_valid[F_rd]         <= 1'b1;
// `ifdef USE_DEFENSE_STT
//         renameTB_srcIsTainted[F_rd]  <= F_srcIsTainted;
// `ifndef STT_CHEAT_NO_UNTAINT
//         renameTB_srcYRoT[F_rd]       <= F_srcYRoT;
// `endif
//         renameTB_IsAccessInstr[F_rd] <= F_IsAccessInstr;
// `endif
      end
    end
  end



  always @(posedge clk) begin
  integer j;
    if (rst) begin
      for (j=0; j<`RF_SIZE; j++) begin
        renameTB_ROBlink[j]  <= `RF_SIZE_LOG'd0;   // NAVID Patch
      end
    end else if (!ROB_full && F_wen) begin
      renameTB_ROBlink[F_rd] <= ROB_tail;
    end
  end


  // STEP.: use renameTB to compute STT signals
// `ifdef USE_DEFENSE_STT

//   // STEP..1: let the event of commit instruction happens first
//   wire [`RF_SIZE-1:0] renameTB_srcIsTainted_forwarded;
//   wire [`RF_SIZE-1:0] renameTB_IsAccessInstr_forwarded;

//   // STEP..1.1: srcIsTainted
// `ifdef STT_CHEAT_NO_UNTAINT
//   assign renameTB_srcIsTainted_forwarded =
//     renameTB_srcIsTainted
//     & ~({`RF_SIZE'b0, renameTB_clearEntry}[`RF_SIZE-1:0] << C_rd);
// `else
//   genvar j;
//   generate  
//   for(j=0;j<`RF_SIZE;j=j+1)
//     assign renameTB_srcIsTainted_forwarded[j] =
//       renameTB_srcIsTainted[j]
//       && !(C_valid && renameTB_srcYRoT[j]==ROB_head);
//   endgenerate
// `endif

//   // STEP..1.2: srcIsTainted
//   assign renameTB_IsAccessInstr_forwarded =
//     renameTB_IsAccessInstr
//     & ~({`RF_SIZE'b0, renameTB_clearEntry}[`RF_SIZE-1:0] << C_rd);

//   // STEP..2: compute the taint of this instruction
//   wire F_rs1_dstIsTainted, F_rs2_dstIsTainted;
//   assign F_rs1_dstIsTainted = renameTB_IsAccessInstr_forwarded[F_rs1] || renameTB_srcIsTainted_forwarded[F_rs1];
//   assign F_rs2_dstIsTainted = renameTB_IsAccessInstr_forwarded[F_rs2] || renameTB_srcIsTainted_forwarded[F_rs2];
//   assign F_srcIsTainted = F_rs1_used && F_rs1_dstIsTainted
//                        || F_rs2_used && F_rs2_dstIsTainted;


//   // STEP..3: compute the YRoT of this instruction
// `ifndef STT_CHEAT_NO_UNTAINT
//   wire [`ROB_SIZE_LOG-1:0] F_rs1_dstYRoT, F_rs2_dstYRoT;
//   wire F_rs1_isYounger;
//   assign F_rs1_dstYRoT = renameTB_IsAccessInstr_forwarded[F_rs1]? renameTB_ROBlink[F_rs1]:
//                                                                   renameTB_srcYRoT[F_rs1];
//   assign F_rs2_dstYRoT = renameTB_IsAccessInstr_forwarded[F_rs2]? renameTB_ROBlink[F_rs2]:
//                                                                   renameTB_srcYRoT[F_rs2];
//   assign F_rs1_isYounger =
//     (F_rs1_dstIsTainted && F_rs2_dstIsTainted)?
//       ((ROB_tail - F_rs1_dstYRoT) < (ROB_tail - F_rs2_dstYRoT)):
//     (F_rs1_dstIsTainted && !F_rs2_dstIsTainted)?
//       1'b1:
//       1'b0;
//   assign F_srcYRoT =
//     (F_rs1_used && F_rs2_used)?
//       (F_rs1_isYounger? F_rs1_dstYRoT:F_rs2_dstYRoT):
//     (F_rs1_used && !F_rs2_used)?
//       F_rs1_dstYRoT:
//       F_rs2_dstYRoT;
// `endif
// `endif

    
endmodule
