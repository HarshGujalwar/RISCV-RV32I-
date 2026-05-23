`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 21.03.2026 11:10:18
// Design Name: 
// Module Name: pc_new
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

module pc_new(
    input clk,
    input rst,
    input pc_en,
    input [31:0] pc_jump_addr,
    input [31:0] btb_target_pc,
    input btb_pc_valid,
    input btb_pc_predictTaken,
    input jump_en,
    input csr_jump_en,          // new
    input [31:0] csr_jump_addr, // new
    (* keep = "true", mark_debug = "true" *) output reg [31:0] pc
);
    
    reg [31:0] pc_next;
    
    // Sequential: update PC on clock edge
    always @(posedge clk) begin
        if (rst)
            pc <= 32'h00000000;
        else if (pc_en)
            pc <= pc_next;
    end
    
    // Combinational: next PC logic with priority
    always @(*) begin
        pc_next = pc + 32'h4;   // default

        // Highest priority: CSR branch (MRET or trap)
        if (csr_jump_en)
            pc_next = csr_jump_addr;
        // Second priority: normal jump (JAL/JALR/branch)
        else if (jump_en)
            pc_next = pc_jump_addr;
        // Lowest priority: BTB prediction
        else if (btb_pc_valid && btb_pc_predictTaken)
            pc_next = btb_target_pc;
    end
    
endmodule
