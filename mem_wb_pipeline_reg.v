`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 25.03.2026 00:47:29
// Design Name: 
// Module Name: mem_wb_pipeline_reg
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

module mem_wb_pipeline_reg(
    input clk,
    input rst,
    input mem_wb_pipeline_en,
    
    // Existing MEM inputs
    input mem_wb_load,
    input mem_wb_reg_file,
    input [31:0] mem_read_data,
    input [31:0] mem_calculated_result,
    input [4:0] mem_wb_rd,
    
    // New CSR inputs from MEM stage
    input        mem_csr_we,
    input [11:0] mem_csr_addr,
    input [31:0] mem_csr_wdata,
    input        mem_invalid_inst,
    input        mem_is_ecall,
    input        mem_is_mret,
    input [31:0] mem_pc, // PC of instruction in MEM stage
    input mem_read_data_valid,               
    
    // Existing WB outputs
    (* keep = "true", mark_debug = "true" *) output reg wb_load,
    (* keep = "true", mark_debug = "true" *) output reg wb_reg_file,
    (* keep = "true", mark_debug = "true" *) output reg [31:0] wb_read_data,
    (* keep = "true", mark_debug = "true" *) output reg [31:0] wb_calculated_result,
    (* keep = "true", mark_debug = "true" *) output reg [4:0] wb_rd,
    
    // New CSR outputs for WB stage
    (* keep = "true", mark_debug = "true" *) output reg        wb_csr_we,
    (* keep = "true", mark_debug = "true" *) output reg [11:0] wb_csr_addr,
    (* keep = "true", mark_debug = "true" *) output reg [31:0] wb_csr_wdata,
    (* keep = "true", mark_debug = "true" *) output reg        wb_invalid_inst,
    (* keep = "true", mark_debug = "true" *) output reg        wb_is_ecall,
    (* keep = "true", mark_debug = "true" *) output reg        wb_is_mret,
    (* keep = "true", mark_debug = "true" *) output reg [31:0] wb_pc,
    (* keep = "true", mark_debug = "true" *) output reg wb_read_data_valid
);

    always @(posedge clk) begin
        if (rst) begin
            // Existing resets
            wb_load <= 1'b0;
            wb_reg_file <= 1'b0;
            wb_calculated_result <= 32'h00000000;
            wb_rd <= 5'b00000;
            wb_read_data <= 32'h00000000;
            wb_read_data_valid <= 1'b0;
            
            // New resets
            wb_csr_we <= 1'b0;
            wb_csr_addr <= 12'h000;
            wb_csr_wdata <= 32'h00000000;
            wb_invalid_inst <= 1'b0;
            wb_is_ecall <= 1'b0;
            wb_is_mret <= 1'b0;
            wb_pc <= 32'h00000000;
            
        end else if (mem_wb_pipeline_en) begin
            // Existing data
            wb_load <= mem_wb_load;
            wb_reg_file <= mem_wb_reg_file;
            wb_calculated_result <= mem_calculated_result;
            wb_rd <= mem_wb_rd;
            wb_read_data <= mem_read_data;
            wb_read_data_valid <= mem_read_data_valid;
            
            // New CSR data
            wb_csr_we <= mem_csr_we;
            wb_csr_addr <= mem_csr_addr;
            wb_csr_wdata <= mem_csr_wdata;
            wb_invalid_inst <= mem_invalid_inst;
            wb_is_ecall <= mem_is_ecall;
            wb_is_mret <= mem_is_mret;
            wb_pc <= mem_pc;
            
            
        end
    end

endmodule