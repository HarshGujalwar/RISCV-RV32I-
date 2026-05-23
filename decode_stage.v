`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 21.03.2026 12:17:00
// Design Name: 
// Module Name: decode_stage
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
`include "m_definitions.vh"

module decode_stage(
    input clk,
    input rst,
    input id_flush,
    
    //instruction from instruction memory
    input [31:0] instruction_in,
    
    // reg file writeback
    input reg_file_wr_en,
    input [4:0] reg_file_wr_addr,
    input [31:0] reg_file_wr_data,
    
    (* keep = "true", mark_debug = "true" *) output wire [31:0] op1,
    (* keep = "true", mark_debug = "true" *) output wire [31:0] op2,
    (* keep = "true", mark_debug = "true" *) output wire [4:0] rs1,
    (* keep = "true", mark_debug = "true" *) output wire [4:0] rs2,
    (* keep = "true", mark_debug = "true" *) output wire [4:0] rd,
    (* keep = "true", mark_debug = "true" *) output reg [31:0] immediate,
    (* keep = "true", mark_debug = "true" *) output wire [6:0] opcode,
    (* keep = "true", mark_debug = "true" *) output wire alu_src,
    (* keep = "true", mark_debug = "true" *) output wire invalid_inst,
    (* keep = "true", mark_debug = "true" *) output wire m_type_inst,
    (* keep = "true", mark_debug = "true" *) output wire [6:0] func7,
    (* keep = "true", mark_debug = "true" *) output wire [2:0] func3,
    (* keep = "true", mark_debug = "true" *) output wire mem_write,
    (* keep = "true", mark_debug = "true" *) output wire [2:0] mem_load_type,
    (* keep = "true", mark_debug = "true" *) output wire[1:0] mem_store_type,
    (* keep = "true", mark_debug = "true" *) output wire wb_load,
    (* keep = "true", mark_debug = "true" *) output wire wb_reg_file
);
    wire [31:0] instruction;

    assign instruction = id_flush ? 32'h00000013 : instruction_in;  //flush instruction if id_flush is 1

    assign opcode = instruction[6:0];
    assign rd = instruction[11:7];
    assign rs1 = instruction[19:15];
    assign rs2 = instruction[24:20];
    assign func7 = instruction[31:25];
    assign func3 = instruction[14:12];

    always @(*) begin
        case (opcode)
            `OPCODE_STYPE: 
                immediate = {{20{instruction[31]}},instruction[31:25],instruction[11:7]}; 
            `OPCODE_JTYPE: 
                immediate = {{11{instruction[31]}},instruction[31],instruction[19:12],instruction[20],instruction[30:21],1'b0};
            `OPCODE_BTYPE: 
                immediate = {{19{instruction[31]}},instruction[31],instruction[7],instruction[30:25],instruction[11:8],1'b0};
            `OPCODE_UTYPE: 
                immediate = {instruction[31:12],`ZERO_12BIT};
            `OPCODE_AUIPC: 
                immediate = {instruction[31:12],`ZERO_12BIT};
            default:       
                immediate = {{20{instruction[31]}},instruction[31:20]};
        endcase
    end
    
    // Instantiate the controller module
    decode_controller decode_controller_inst (
        .opcode(opcode),
        .func3(func3),
        .func7(func7),
        .ex_alu_src(alu_src),
        .mem_write(mem_write),
        .mem_load_type(mem_load_type),
        .mem_store_type(mem_store_type),
        .wb_load(wb_load),
        .wb_reg_file(wb_reg_file),
        .invalid_inst(invalid_inst),
        .m_type_inst(m_type_inst)
    );

    // Instantiate the register file module
    register_file register_file_inst (
        .clk(clk),
        .rst(rst),
        .wr_en(reg_file_wr_en),
        .wr_addr(reg_file_wr_addr),
        .wr_data(reg_file_wr_data),
        .rs1_addr(rs1),
        .rs2_addr(rs2),
        .op1(op1),
        .op2(op2)
    );


endmodule
