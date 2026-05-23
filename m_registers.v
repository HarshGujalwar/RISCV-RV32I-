`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 24.03.2026 00:17:07
// Design Name: 
// Module Name: m_registers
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

module m_registers(
    // CONTROL INPUTS
    input  wire clk, resetn,
    input  wire [`MUX_MULTA_LENGTH-1:0]   mux_multA,
    input  wire [`MUX_MULTB_LENGTH-1:0]   mux_multB,
    input  wire sub_neg,
    input  wire [`MUX_R_LENGTH-1:0] mux_R,
    input  wire [`MUX_D_LENGTH-1:0] mux_D,
    input  wire [`MUX_Z_LENGTH-1:0] mux_Z,
    // DATA INPUTS
    input  wire [31:0] rs1, rs2,
    input  wire [31:0] rs1_neg, rs2_neg,
    input  wire [31:0] sub_result,
    input  wire [65:0] product,
    // DATA OUTPUTS
    (* keep = "true", mark_debug = "true" *) output reg signed [32:0] mult_a,
    (* keep = "true", mark_debug = "true" *) output reg signed [32:0] mult_b,
    (* keep = "true", mark_debug = "true" *) output reg  [31:0] R,
    (* keep = "true", mark_debug = "true" *) output reg  [62:0] D,
    (* keep = "true", mark_debug = "true" *) output reg  [31:0] Z
);

reg [31:0] next_R;
reg [62:0] next_D;
reg [31:0] next_Z;
reg [65:0] next_P;
reg [65:0] P;
reg signed [32:0] next_mult_a, next_mult_b;

always @(posedge clk) begin
    if(!resetn) begin
        R <= 32'd0;
        D <= 63'd0;
        Z <= 32'd0;
        P <= 66'd0;
        mult_a <= 33'd0;
        mult_b <= 33'd0;
    end else begin
        R <= next_R;
        D <= next_D;
        Z <= next_Z;
        P <= next_P;
        mult_a <= next_mult_a;
        mult_b <= next_mult_b;
    end
end

always @(*) begin
    next_R = R;
    next_D = D;
    next_Z = Z;
    next_P = product;
    
    next_mult_a = {1'b0, R};
    next_mult_b = {1'b0, D[62:31]};

    case (mux_R)
        `MUX_R_KEEP:       next_R = R;
        `MUX_R_A:          next_R = rs1;
        `MUX_R_A_NEG:      next_R = rs1_neg;
        `MUX_R_SUB_KEEP:   next_R = sub_neg ? R : sub_result;
        `MUX_R_MULT_LOWER: next_R = P[31:0];
    endcase

    case (mux_D)
        `MUX_D_KEEP:  next_D = D;
        `MUX_D_B:     next_D = {rs2, 31'd0};
        `MUX_D_B_NEG: next_D = {rs2_neg, 31'd0};
        `MUX_D_SHR:   next_D = {1'b0, D[62:1]};
    endcase

    case (mux_Z)
        `MUX_Z_KEEP:    next_Z = Z;
        `MUX_Z_ZERO:    next_Z = 32'd0;
        `MUX_Z_SHL_ADD: begin
            next_Z[31:1] = Z[30:0];
            next_Z[0]    = sub_neg ? 1'b0 : 1'b1;
        end
        `MUX_Z_MULT_UPPER: next_Z = ((mux_multA == `MUX_MULTA_R_SIGNED || mux_multB == `MUX_MULTB_D_SIGNED)) ?
                                     {P[65], P[62:32]} : P[63:32];
    endcase

    case (mux_multA)
        `MUX_MULTA_R_UNSIGNED: next_mult_a[32] = 1'b0;
        `MUX_MULTA_R_SIGNED  : next_mult_a[32] = R[31];
        `MUX_MULTA_ZERO      : next_mult_a     = 33'd0;
    endcase

    case (mux_multB)
        `MUX_MULTB_D_UNSIGNED: next_mult_b[32] = 1'b0;
        `MUX_MULTB_D_SIGNED  : next_mult_b[32] = D[62];
        `MUX_MULTB_ZERO      : next_mult_b     = 33'd0;
    endcase
end

endmodule
