`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 25.03.2026 00:38:10
// Design Name: 
// Module Name: ex_mem_pipeline_reg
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
module ex_mem_pipeline_reg(
    input clk,
    input rst,
    input pipeline_flush,
    input pipeline_en,

    // Existing EX inputs
    input [31:0] ex_result,
    input [31:0] ex_op2_selected,
    input ex_memory_write,
    input [2:0] ex_memory_load_type,
    input [1:0] ex_memory_store_type,
    input ex_wb_load,
    input ex_wb_reg_file,
    input [4:0] ex_wb_rd,
    input  [31:0] ex_pc,

    // New CSR inputs
    input        ex_csr_we,
    input [11:0] ex_csr_addr,
    input [31:0] ex_csr_wdata,
    input        ex_invalid_inst,
    input        ex_is_ecall,
    input        ex_is_mret,      // optional, for debugging

    // Existing MEM outputs
    (* keep = "true", mark_debug = "true" *) output reg [31:0] mem_result,
    (* keep = "true", mark_debug = "true" *) output reg [31:0] mem_op2_selected,
    (* keep = "true", mark_debug = "true" *) output reg mem_memory_write,
    (* keep = "true", mark_debug = "true" *) output reg mem_memory_read,
    (* keep = "true", mark_debug = "true" *) output reg [2:0] mem_memory_load_type,
    (* keep = "true", mark_debug = "true" *) output reg [1:0] mem_memory_store_type,
    (* keep = "true", mark_debug = "true" *) output reg mem_wb_load,
    (* keep = "true", mark_debug = "true" *) output reg mem_wb_reg_file,
    (* keep = "true", mark_debug = "true" *) output reg [4:0] mem_wb_rd,
    (* keep = "true", mark_debug = "true" *) output reg [31:0] mem_pc,

    // New CSR outputs
    (* keep = "true", mark_debug = "true" *) output reg        mem_csr_we,
    (* keep = "true", mark_debug = "true" *) output reg [11:0] mem_csr_addr,
    (* keep = "true", mark_debug = "true" *) output reg [31:0] mem_csr_wdata,
    (* keep = "true", mark_debug = "true" *) output reg        mem_invalid_inst,
    (* keep = "true", mark_debug = "true" *) output reg        mem_is_ecall,
    (* keep = "true", mark_debug = "true" *) output reg        mem_is_mret
);

    always @(posedge clk) begin
        if (rst) begin
            // Existing resets
            mem_result <= 32'h00000000;
            mem_op2_selected <= 32'h00000000;
            mem_memory_write <= 1'b0;
            mem_memory_read <= 1'b0;
            mem_memory_load_type <= 3'b111;
            mem_memory_store_type <= 2'b11;
            mem_wb_load <= 1'b0;
            mem_wb_reg_file <= 1'b0;
            mem_wb_rd <= 5'b00000;
            mem_pc <= 32'h00000000;

            // New resets
            mem_csr_we <= 1'b0;
            mem_csr_addr <= 12'h000;
            mem_csr_wdata <= 32'h00000000;
            mem_invalid_inst <= 1'b0;
            mem_is_ecall <= 1'b0;
            mem_is_mret <= 1'b0;

        end else if (pipeline_flush) begin
            // Flush only control signals (data can be garbage)
            mem_memory_write <= 1'b0;
            mem_memory_read <= 1'b0;
            mem_csr_we <= 1'b0;
            mem_invalid_inst <= 1'b0;
            mem_is_ecall <= 1'b0;
            mem_is_mret <= 1'b0;
            // Optionally also clear wb_reg_file if needed
            mem_wb_reg_file <= 1'b0;
            mem_wb_load <= 1'b0;
            mem_pc <= 32'h00000000;
            
        end else if (pipeline_en) begin
            // Existing data
            mem_result <= ex_result;
            mem_op2_selected <= ex_op2_selected;
            mem_memory_write <= ex_memory_write;
            mem_memory_read <= ex_wb_load;   // load instruction -> read memory
            mem_memory_load_type <= ex_memory_load_type;
            mem_memory_store_type <= ex_memory_store_type;
            mem_wb_load <= ex_wb_load;
            mem_wb_reg_file <= ex_wb_reg_file;
            mem_wb_rd <= ex_wb_rd;
            mem_pc <= ex_pc;

            // New CSR data
            mem_csr_we <= ex_csr_we;
            mem_csr_addr <= ex_csr_addr;
            mem_csr_wdata <= ex_csr_wdata;
            mem_invalid_inst <= ex_invalid_inst;
            mem_is_ecall <= ex_is_ecall;
            mem_is_mret <= ex_is_mret;
        end
    end

endmodule
