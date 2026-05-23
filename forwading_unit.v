`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.03.2026 18:41:40
// Design Name: 
// Module Name: forwading_unit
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

module forwarding_unit(
    input [4:0] rs1,
    input [4:0] rs2,
    input [4:0] rd_mem,
    input [4:0] rd_wb,
    input reg_file_wr_mem,
    input reg_file_wr_wb,

    (* keep = "true", mark_debug = "true" *) output reg [1:0] forward_a_cntl,
    (* keep = "true", mark_debug = "true" *) output reg [1:0] forward_b_cntl
);

    wire valid_rs1_mem;
    wire valid_rs1_wb;
    wire valid_rs2_mem;
    wire valid_rs2_wb;


    assign valid_rs1_mem = rs1 == rd_mem && rd_mem != 5'b00000 && reg_file_wr_mem;
    assign valid_rs1_wb = rs1 == rd_wb && rd_wb != 5'b00000 && reg_file_wr_wb;
    assign valid_rs2_mem = rs2 == rd_mem && rd_mem != 5'b00000 && reg_file_wr_mem;
    assign valid_rs2_wb = rs2 == rd_wb && rd_wb != 5'b00000 && reg_file_wr_wb;

    always @(*) begin
        forward_a_cntl = valid_rs1_mem ? `FORWARD_MEM :
                        valid_rs1_wb  ? `FORWARD_WB  :
                                        `FORWARD_ORG;

        forward_b_cntl = valid_rs2_mem ? `FORWARD_MEM :
                        valid_rs2_wb  ? `FORWARD_WB  :
                                        `FORWARD_ORG;
    end

endmodule
