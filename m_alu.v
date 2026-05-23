`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 24.03.2026 00:20:05
// Design Name: 
// Module Name: m_alu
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

module m_alu(
    input  wire [`MUX_DIV_REM_LENGTH-1:0] mux_div_rem,
    input  wire [31:0] R, 
    input  wire [62:0] D, 
    input  wire [31:0] Z, 
    input  wire signed [32:0] mult_a,
    input  wire signed [32:0] mult_b,
    (* keep = "true", mark_debug = "true" *) output wire sub_neg,
    (* keep = "true", mark_debug = "true" *) output wire [31:0] sub_result,
    (* keep = "true", mark_debug = "true" *) output reg  [31:0] div_rem,
    (* keep = "true", mark_debug = "true" *) output reg  [31:0] div_rem_neg,
    (* keep = "true", mark_debug = "true" *) output reg  signed [65:0] product
);

//// SUBTRACTOR (FOR DIVISION)
wire [62:0] sub_a = {31'd0, R}; // Add 0 to the left
wire [62:0] sub_b = D;

// Use explicit 64-bit expansion to avoid $signed() casting bugs in Vivado
wire [63:0] sub_a_ext = {1'b0, sub_a};
wire [63:0] sub_b_ext = {1'b0, sub_b};
wire [63:0] sub_res   = sub_a_ext - sub_b_ext;

assign sub_result = sub_res[31:0];
assign sub_neg    = sub_res[63]; // 64th bit acts as the sign flag

//// MULTIPLIER
always @(*) begin
    product = mult_a * mult_b;
end

//// DIVISION/REMAINDER SELECTION
always @(*) begin
    case(mux_div_rem)
        `MUX_DIV_REM_R: div_rem = R;
        `MUX_DIV_REM_Z: div_rem = Z;
        default: div_rem = R;
    endcase
    div_rem_neg = -div_rem;
end

endmodule
