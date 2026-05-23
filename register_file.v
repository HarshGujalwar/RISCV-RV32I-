`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 21.03.2026 12:24:15
// Design Name: 
// Module Name: register_file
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

module register_file (
    input clk,
    input rst,              // Reset signal

    input wr_en,
    input [4:0] wr_addr,
    input [31:0] wr_data,

    input [4:0] rs1_addr,
    input [4:0] rs2_addr,

    (* keep = "true", mark_debug = "true" *) output wire [31:0] op1,
    (* keep = "true", mark_debug = "true" *) output wire [31:0] op2
);

    reg [31:0] reg_file [31:0];

    integer i;

    wire [31:0] op1_forwarded;
    wire [31:0] op2_forwarded;

    // Operand forwarding if read and write addr are same
    assign op1_forwarded = ((rs1_addr == wr_addr) && wr_en) ? wr_data : reg_file[rs1_addr];
    assign op2_forwarded = ((rs2_addr == wr_addr) && wr_en) ? wr_data : reg_file[rs2_addr];

    // x0 is hardwired to 0
    assign op1 = (rs1_addr == 0) ? 32'b0 : op1_forwarded;
    assign op2 = (rs2_addr == 0) ? 32'b0 : op2_forwarded;

    // Reset + Write operation
    always @(posedge clk) begin
        if (rst) begin
            // Initialize all registers to 0
            for (i = 0; i < 32; i = i + 1) begin
                reg_file[i] <= 32'b0;
            end
        end 
        else if (wr_en && wr_addr != 0) begin
            reg_file[wr_addr] <= wr_data;
        end
    end

endmodule
