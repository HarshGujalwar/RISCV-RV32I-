`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 22.03.2026 11:35:13
// Design Name: 
// Module Name: pc_jump
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
`include "decode.vh"

//module pc_jump(
//    input [31:0] pc,
//    input [31:0] immediate,
//    input [31:0] op1,
//    input [6:0] opcode,
//    input [2:0] func3,
//    input lt_flag,
//    input ltu_flag,
//    input zero_flag,
//    input predictedTaken,
//    output [31:0] update_pc,
//    output [31:0] jump_addr,
//    output modify_pc,
//    output update_btb
//);

//    wire [31:0] input_a, input_b;
//    wire jump_inst, branch_inst;
//    wire jalr_inst;
//    wire branch_taken;
//    wire jump_en;
//    wire [31:0] adder_out;
//    wire [31:0] pc_inc;

//    assign jalr_inst = opcode ==`OPCODE_IJALR;
//    assign jump_inst = (opcode ==`OPCODE_JTYPE) || jalr_inst;
//    assign branch_inst = (opcode == `OPCODE_BTYPE);

//    assign update_btb = jump_inst || branch_inst;

//    // Compute branch/jump enable
//    wire beq  = (func3 == `BTYPE_BEQ);
//    wire bne  = (func3 == `BTYPE_BNE);
//    wire blt  = (func3 == `BTYPE_BLT);
//    wire bge  = (func3 == `BTYPE_BGE);
//    wire bltu = (func3 == `BTYPE_BLTU);
//    wire bgeu = (func3 == `BTYPE_BGEU);

//    assign branch_taken = (beq && zero_flag)||(bne && ~zero_flag)||(blt && lt_flag)||(bge  && ~lt_flag)||(bltu &&  ltu_flag)||(bgeu && ~ltu_flag);

//    assign jump_en = jump_inst || (branch_inst && branch_taken);

//    assign modify_pc = jump_en ^ predictedTaken;
    
//    assign input_a = jalr_inst ? op1 : pc;
//    assign adder_out = input_a + immediate;
//    assign jump_addr = jalr_inst ? (adder_out & 32'hFFFFFFFE) : adder_out;

//    assign pc_inc = pc + 32'h4;
//    assign update_pc = predictedTaken ? pc_inc : jump_addr;


//endmodule

module pc_jump(
    input [31:0] pc,
    input [31:0] immediate,
    input [31:0] op1,
    input [6:0] opcode,
    input [2:0] func3,
    input lt_flag,
    input ltu_flag,
    input zero_flag,
    input predictedTaken,
    input [31:0] predicted_target_addr,

    (* keep = "true", mark_debug = "true" *) output [31:0] update_pc,
    (* keep = "true", mark_debug = "true" *) output [31:0] jump_addr,
    output modify_pc,
    output update_btb
);

    // -----------------------------
    // Instruction type detection
    // -----------------------------
    wire jalr_inst   = (opcode == `OPCODE_IJALR);
    wire jump_inst   = (opcode == `OPCODE_JTYPE) || jalr_inst;
    wire branch_inst = (opcode == `OPCODE_BTYPE);

    // -----------------------------
    // Branch type decoding
    // -----------------------------
    wire beq  = (func3 == `BTYPE_BEQ);
    wire bne  = (func3 == `BTYPE_BNE);
    wire blt  = (func3 == `BTYPE_BLT);
    wire bge  = (func3 == `BTYPE_BGE);
    wire bltu = (func3 == `BTYPE_BLTU);
    wire bgeu = (func3 == `BTYPE_BGEU);

    // -----------------------------
    // Branch decision (EX stage truth)
    // -----------------------------
    wire branch_taken =
        (beq  &&  zero_flag) ||
        (bne  && ~zero_flag) ||
        (blt  &&  lt_flag)   ||
        (bge  && ~lt_flag)   ||
        (bltu &&  ltu_flag)  ||
        (bgeu && ~ltu_flag);

    // -----------------------------
    // Final decision: should PC jump?
    // -----------------------------
    wire jump_en = jump_inst || (branch_inst && branch_taken);

    // -----------------------------
    // Target address calculation
    // -----------------------------
    wire [31:0] base_addr  = jalr_inst ? op1 : pc;
    wire [31:0] adder_out  = base_addr + immediate;

    assign jump_addr = jalr_inst ? (adder_out & 32'hFFFFFFFE) : adder_out;

    // Sequential PC
    wire [31:0] pc_inc = pc + 32'd4;

    // -----------------------------
    // Misprediction detection
    // -----------------------------

    // Target mismatch only matters if prediction was taken
    wire target_mismatch = predictedTaken && (predicted_target_addr != jump_addr);

    // Flush if:
    // 1. Direction wrong
    // 2. OR direction correct but target wrong
    assign modify_pc = (jump_en ^ predictedTaken) || (jump_en && target_mismatch);

    // -----------------------------
    // Correct PC (EX stage output)
    // -----------------------------
    assign update_pc = jump_en ? jump_addr : pc_inc;

    // -----------------------------
    // BTB update (optional policy)
    // -----------------------------
    assign update_btb = modify_pc;

endmodule
