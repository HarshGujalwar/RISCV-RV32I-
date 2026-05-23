`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 22.03.2026 11:16:05
// Design Name: 
// Module Name: if_id_pipeline_reg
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


module if_id_pipeline_reg(
        input clk,
        input rst,
        input pipeline_flush,
        input pipeline_en,
            
        input if_flush,
        input [31:0] if_pc,
        input [31:0] if_instruction,
        input if_pred_taken,
    
        (* keep = "true", mark_debug = "true" *) output reg id_flush,
        (* keep = "true", mark_debug = "true" *) output reg [31:0] id_pc,
        (* keep = "true", mark_debug = "true" *) output reg [31:0] id_instruction,
        (* keep = "true", mark_debug = "true" *) output reg id_pred_taken
    );
    
    always @(posedge clk) begin
        if (rst) begin
            id_pc <= 32'b0;
            id_instruction <= 32'h00000013; // NOP
            id_pred_taken <= 1'b0;
            id_flush <= 1'b0;
    
        end else if (pipeline_flush) begin
            id_pc <= 32'b0;
            id_instruction <= 32'h00000013; // insert bubble
            id_pred_taken <= 1'b0;
            id_flush <= 1'b1;
    
        end else if (pipeline_en) begin
            id_pc <= if_pc;
            id_instruction <= if_instruction;
            id_pred_taken <= if_pred_taken;
            id_flush <= if_flush;
        end
    end
endmodule
