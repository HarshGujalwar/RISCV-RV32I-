`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 25.03.2026 00:35:54
// Design Name: 
// Module Name: writeback_stage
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


module writeback_stage(
    input wb_load,
    input [31:0] mem_read_data,
    input [31:0] alu_result,

    (* keep = "true", mark_debug = "true" *) output [31:0] wb_result
);
    assign wb_result = wb_load ? mem_read_data : alu_result;

endmodule
//module writeback_stage(
//    input wb_load,
//    input [31:0] mem_read_data,
//    input [31:0] alu_result,
//    input read_data_valid,
//    input [31:0] axi_read_data,
//    input [4:0]wb_rd,

//    output reg [31:0] wb_result,
//    output reg [4:0] wb_rd_out
//);

//reg flag;
//reg [4:0] wb_rd_o;
//reg [31:0] wb_result_o;

//    always@(*)begin
//            wb_result = wb_load ? mem_read_data : alu_result;
        
//    end
//     always @(posedge wb_load)begin
//        wb_rd_o = wb_rd;
//        flag = 1'b1;
        
//    end
    
//    always @(posedge read_data_valid)begin
//       // flag <= 1'b1;
//        wb_result_o = axi_read_data;
        
        
//    end


//  always @(flag )
//  begin
//  wb_result = wb_result_o;
//  wb_rd_out = wb_rd_o;
//  flag = 1'b0;
////  wb_result = 32'h0;
////  wb_rd_out = 5'h0;
//  end


//endmodule
