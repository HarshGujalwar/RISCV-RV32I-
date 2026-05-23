`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 22.03.2026 12:11:34
// Design Name: 
// Module Name: alu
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

module alu(
    input [31:0] op1,
    input [31:0] op2,
    input [3:0] ALUControl,

    (* keep = "true", mark_debug = "true" *) output reg [31:0] result,
    (* keep = "true", mark_debug = "true" *) output lt_flag,   // signed comparison
    (* keep = "true", mark_debug = "true" *) output ltu_flag,  // unsigned comparison
    (* keep = "true", mark_debug = "true" *) output zero_flag  // result == 0
);
    assign lt_flag = $signed(op1) < $signed(op2);
    assign ltu_flag = op1 < op2;

    always @(*) begin
        case (ALUControl)
            `ALU_ADD:  result = op1 + op2;
            `ALU_SUB:  result = op1 - op2;
            `ALU_AND:  result = op1 & op2;
            `ALU_OR:   result = op1 | op2;
            `ALU_XOR:  result = op1 ^ op2;
            `ALU_SLL:  result = op1 << op2[4:0];    // Shift left logical - lower 5 bits used according to RISCV Spec
            `ALU_SRL:  result = op1 >> op2[4:0];    // Shift right logical
            `ALU_SRA:  result = $signed(op1) >>> op2[4:0];   // Shift right arithmetic
            `ALU_SLT:  result = lt_flag ? 32'd1 : 32'd0;
            `ALU_SLTU: result = ltu_flag ? 32'd1 : 32'd0;
            default:  result = 32'b0;
        endcase
    end

    assign zero_flag = (result == 32'b0);

endmodule
