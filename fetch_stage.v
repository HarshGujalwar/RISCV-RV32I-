`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 21.03.2026 10:49:46
// Design Name: 
// Module Name: fetch_stage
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

module fetch_stage(
    input clk,
    input rst,
    input pc_en,
    input flush,
    input [31:0] pc_jump_addr,
    input jump_en,
    input [31:0] btb_target_pc,
    input btb_pc_valid,
    input btb_pc_predictTaken,
    // CSR branch inputs (from CSR unit)
    input csr_jump_en,
    input [31:0] csr_jump_addr,
    (* keep = "true", mark_debug = "true" *) output [31:0] instruction,
    (* keep = "true", mark_debug = "true" *) output [31:0] pc
);
    
    wire [31:0] next_pc;

    pc_new u_pc_new (
        .clk                (clk),
        .rst                (rst),
        .pc_en              (pc_en),
        .pc_jump_addr       (pc_jump_addr),
        .btb_target_pc      (btb_target_pc),
        .btb_pc_valid       (btb_pc_valid),
        .btb_pc_predictTaken(btb_pc_predictTaken),
        .jump_en            (jump_en),
        .csr_jump_en        (csr_jump_en),
        .csr_jump_addr      (csr_jump_addr),
        .pc                 (pc)
    );

    instruction_mem instruction_mem_inst (
        .clk(clk),
        .rst(rst),
        .pc(pc),
        .read_en(pc_en),
        .write_en(1'b0),
        .flush(flush),
        .write_addr(8'hff),
        .write_data(32'h00000000),
        .instruction(instruction)
    );

endmodule
