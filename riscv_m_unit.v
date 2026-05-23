`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.03.2026 20:27:08
// Design Name: 
// Module Name: riscv_m_unit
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
`include "m_definitions.vh"

module riscv_m_unit(
    input  wire clk, 
    input  wire resetn, 
    
    input  wire valid,
    input  wire [31:0] instruction,
    input  wire [31:0] rs1,
    input  wire [31:0] rs2,
    input  wire [4:0] rd,
    input  wire [4:0] rs1_reg,
    input  wire [4:0] rs2_reg,

    (* keep = "true", mark_debug = "true" *) output wire wr,
    (* keep = "true", mark_debug = "true" *) output reg  [31:0] result,
    (* keep = "true", mark_debug = "true" *) output wire busy,
    (* keep = "true", mark_debug = "true" *) output wire ready,
    (* keep = "true", mark_debug = "true" *) output reg  [4:0] result_dest
);

wire [31:0] rs1_neg, rs2_neg;
wire [31:0] R;
wire [62:0] D;
wire [31:0] Z;
wire signed [32:0] mult_a;
wire signed [32:0] mult_b;
wire sub_neg;
wire [31:0] sub_result;
wire [31:0] div_rem;     
wire [31:0] div_rem_neg; 
wire signed [65:0] product;

wire [`MUX_R_LENGTH-1:0] mux_R;
wire [`MUX_D_LENGTH-1:0] mux_D;
wire [`MUX_Z_LENGTH-1:0] mux_Z;
wire [`MUX_MULTA_LENGTH-1:0] mux_multA;
wire [`MUX_MULTB_LENGTH-1:0] mux_multB;
wire [`MUX_DIV_REM_LENGTH-1:0] mux_div_rem;
wire [`MUX_OUT_LENGTH-1:0] mux_out;

// FIXED: Removed the rs1_hold / rs2_hold overrides. The Pipeline Forwarding Unit is trusted directly.
m_controller controller (
    .clk(clk), .resetn(resetn), .pcpi_valid(valid),
    .instruction(instruction), .rs1(rs1), .rs2(rs2),
    .mux_R(mux_R), .mux_D(mux_D), .mux_Z(mux_Z), .mux_multA(mux_multA), .mux_multB(mux_multB),
    .mux_div_rem(mux_div_rem), .mux_out(mux_out), .pcpi_ready(ready), .pcpi_wr(wr), .pcpi_busy(busy),
    .rs1_neg(rs1_neg), .rs2_neg(rs2_neg)
);

m_registers registers(
    .clk(clk), .resetn(resetn), .mux_multA(mux_multA), .mux_multB(mux_multB), .sub_neg(sub_neg), .mux_R(mux_R), .mux_D(mux_D), .mux_Z(mux_Z),
    .rs1(rs1), .rs2(rs2), .rs1_neg(rs1_neg), .rs2_neg(rs2_neg), .sub_result(sub_result), .product(product),
    .mult_a(mult_a), .mult_b(mult_b), .R(R), .D(D), .Z(Z)
);

m_alu alu(
    .mux_div_rem(mux_div_rem),
    .R(R), .D(D), .Z(Z), .mult_a(mult_a), .mult_b(mult_b),
    .sub_neg(sub_neg),
    .sub_result(sub_result), .div_rem(div_rem), .div_rem_neg(div_rem_neg), .product(product)
);

always @(posedge clk) begin
    if (!resetn)
        result_dest <= 5'd0;
    else if (valid && !busy)
        result_dest <= rd;
end

always @(*) begin
    result = 32'd0; // Prevent latches / undefined states
    case (mux_out)
        `MUX_OUT_ZERO:        result = 32'd0;
        `MUX_OUT_DIV_REM:     result = div_rem;
        `MUX_OUT_DIV_REM_NEG: result = div_rem_neg;
        `MUX_OUT_MULT_LOWER:  result = product[31:0];
        `MUX_OUT_MULT_UPPER:  result = product[63:32];
        `MUX_OUT_ALL1:        result = {32{1'b1}};
        `MUX_OUT_MINUS_1:     result = -32'd1;
        default:              result = 32'd0;
    endcase
end

endmodule