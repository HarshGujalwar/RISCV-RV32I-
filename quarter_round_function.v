`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 18.03.2026 11:12:48
// Design Name: 
// Module Name: quarter_round_function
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


module quarter_round_function(
        input  wire [31:0] a_in,
        input  wire [31:0] b_in,
        input  wire [31:0] c_in,
        input  wire [31:0] d_in,
        output wire [31:0] a_out,
        output wire [31:0] b_out,
        output wire [31:0] c_out,
        output wire [31:0] d_out
    );
    
    wire [31:0] a1, b1, c1, d1;
    wire [31:0] a2, b2, c2, d2;
    
    // Step 1: a += b; d ^= a; d <<<= 16;
    assign a1 = a_in + b_in;
    assign d1 = (d_in ^ a1);
    wire [31:0] d1_rot = {d1[15:0], d1[31:16]}; // Rotate left 16
    
    // Step 2: c += d; b ^= c; b <<<= 12;
    assign c1 = c_in + d1_rot;
    assign b1 = (b_in ^ c1);
    wire [31:0] b1_rot = {b1[19:0], b1[31:20]}; // Rotate left 12

    // Step 3: a += b; d ^= a; d <<<= 8;
    assign a2 = a1 + b1_rot;
    assign d2 = (d1_rot ^ a2);
    wire [31:0] d2_rot = {d2[23:0], d2[31:24]}; // Rotate left 8

    // Step 4: c += d; b ^= c; b <<<= 7;
    assign c2 = c1 + d2_rot;
    assign b2 = (b1_rot ^ c2);
    wire [31:0] b2_rot = {b2[24:0], b2[31:25]}; // Rotate left 7

    // Final outputs
    assign a_out = a2;
    assign b_out = b2_rot;
    assign c_out = c2;
    assign d_out = d2_rot;
    
endmodule
