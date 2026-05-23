`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 22.03.2026 11:26:51
// Design Name: 
// Module Name: execute_stage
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
`define OP_SYSTEM  7'b1110011

module execute_stage(
    input clk, 
    input [31:0] pc,
    input [31:0] op1,
    input [31:0] op2,
    input pipeline_flush,
    input [31:0] immediate,
    input [6:0] func7,
    input [2:0] func3,
    input [6:0] opcode,
    input ex_alu_src,
    input predictedTaken,
    input [31:0] predicted_target_addr,
    input invalid_inst,
    input ex_wb_reg_file,
    input [31:0] m_unit_result,
    input m_unit_wr,
    input m_unit_ready,
    input [4:0] m_unit_dest,
    input [4:0] alu_rd,
    input wb_load_i,
    
    input [1:0] operand_a_forward_cntl,
    input [1:0] operand_b_forward_cntl,
    input [31:0] data_forward_mem,
    input [31:0] data_forward_wb,

    // ========== CSR ADDITIONS ==========
    input  [31:0] csr_rdata,          // old CSR value (from CSR unit)
    input  [31:0] csr_wdata_calc,     // new CSR value (from CSR unit)
    input         csr_is_mret,        // MRET instruction
    input         csr_is_ecall,       // ECALL instruction
    // Outputs to pipeline for CSR writeback
    (* keep = "true", mark_debug = "true" *) output        csr_we,             // write enable for CSR register file
    (* keep = "true", mark_debug = "true" *) output csr_valid_ex,
    (* keep = "true", mark_debug = "true" *) output [11:0] csr_addr,           // address of CSR register
    (* keep = "true", mark_debug = "true" *) output [31:0] csr_wdata,          // data to write to CSR
    (* keep = "true", mark_debug = "true" *) output        is_mret,            // forward MRET flag
    (* keep = "true", mark_debug = "true" *) output        is_ecall,           // forward ECALL flag
    // ==================================

    (* keep = "true", mark_debug = "true" *) output wire [31:0] result,
    (* keep = "true", mark_debug = "true" *) output wire [31:0] op1_selected,
    (* keep = "true", mark_debug = "true" *) output wire [31:0] op2_selected,
    (* keep = "true", mark_debug = "true" *) output wire [31:0] pc_jump_addr,
    (* keep = "true", mark_debug = "true" *) output wire jump_en,
    (* keep = "true", mark_debug = "true" *) output wire update_btb,
    (* keep = "true", mark_debug = "true" *) output wire [31:0] calc_jump_addr,
    (* keep = "true", mark_debug = "true" *) output wire [4:0] wb_rd,
    (* keep = "true", mark_debug = "true" *) output wire wb_reg_file,
    (* keep = "true", mark_debug = "true" *) output reg wb_load_o
);

    wire [3:0] ALUControl;
    reg [31:0] op1_forwarded;
    reg [31:0] op2_forwarded;
    reg [31:0] op1_alu;
    reg [31:0] op2_alu;
    wire [31:0] alu_result;

    wire [31:0] op1_valid;
    wire [31:0] op2_valid;

    wire lt_flag;
    wire ltu_flag;
    wire zero_flag;   
    wire modify_pc;  

    // CSR detection
    wire csr_inst = (opcode == `OP_SYSTEM) && (func3 != 3'b000) && !pipeline_flush;
    // Pass through CSR signals
    assign csr_we    = csr_inst;
    assign csr_addr  = immediate[11:0];
    assign csr_wdata = csr_wdata_calc;
    assign is_mret   = pipeline_flush ? 1'b0 :csr_is_mret;
    assign is_ecall  = pipeline_flush ? 1'b0 : csr_is_ecall;

    // Mux for forwarding operand 1
    always @(*) begin
        case (operand_a_forward_cntl)
            `FORWARD_MEM: op1_forwarded = data_forward_mem;
            `FORWARD_WB:  op1_forwarded = data_forward_wb;
            default:      op1_forwarded = op1;
        endcase
    end

    // Mux for forwarding operand 2
    always @(*) begin
        case (operand_b_forward_cntl)
            `FORWARD_MEM: op2_forwarded = data_forward_mem;
            `FORWARD_WB:  op2_forwarded = data_forward_wb;
            default:      op2_forwarded = op2;
        endcase
    end

    // Pass op2 directly to pipeline stage in case it is used for Load instruction
    assign op2_selected = op2_forwarded;
    assign op1_selected = op1_forwarded;

    always @(*) begin
        case (opcode)
            `OPCODE_IJALR: begin
                op1_alu = pc;
                op2_alu = 32'd4;
            end
            `OPCODE_JTYPE: begin
                op1_alu = pc;
                op2_alu = 32'd4;
            end
            `OPCODE_UTYPE: begin
                op1_alu = 32'h00000000;
                op2_alu = immediate;
            end
            `OPCODE_AUIPC: begin
                op1_alu = pc;
                op2_alu = immediate;
            end
            default: begin
                op1_alu = invalid_inst ? 0 : op1_forwarded;
                op2_alu = ex_alu_src ? immediate : op2_forwarded;
            end      
        endcase
    end
        
    assign op1_valid = pipeline_flush ? 0 : op1_alu;
    assign op2_valid = pipeline_flush ? 0 : op2_alu;
    
    //assign csr_valid_ex = (opcode == 7'b1110011) && (func3 != 3'b000) && !pipeline_flush;
    assign csr_valid_ex = (opcode == `OP_SYSTEM) && !pipeline_flush; // Update : changed for csr by ninad

    // Instantiate the PC Jump Module
    pc_jump pc_jump_inst (
        .pc(pc),
        .immediate(immediate),
        .op1(op1_forwarded),
        .opcode(opcode),
        .func3(func3),
        .lt_flag(lt_flag),
        .ltu_flag(ltu_flag),
        .zero_flag(zero_flag),
        .predictedTaken(predictedTaken),
        .predicted_target_addr(predicted_target_addr),
        .update_pc(pc_jump_addr),
        .jump_addr(calc_jump_addr),
        .modify_pc(jump_en),
        .update_btb(update_btb)
    );

    // Instantiate the ALU Controller
    alu_control alu_control_inst (
        .func3(func3),
        .func7(func7),
        .opcode(opcode),
        .ALUControl(ALUControl)
    );   

    // Instantiate the ALU module
    alu alu_inst (
        .op1(op1_valid),
        .op2(op2_valid),
        .ALUControl(ALUControl),
        .result(alu_result),
        .lt_flag(lt_flag),
        .ltu_flag(ltu_flag),
        .zero_flag(zero_flag)
    );

//    // ========== RESULT SELECTION (CSR added) ==========
    assign result = csr_inst    ? csr_rdata :
                    m_unit_ready ? m_unit_result :
                                   alu_result;

    assign wb_reg_file = csr_inst    ? 1'b1 :
                         m_unit_ready ? m_unit_wr :
                                        ex_wb_reg_file;

    assign wb_rd = csr_inst    ? alu_rd :
                   m_unit_ready ? m_unit_dest :
                   pipeline_flush ? 5'b00000 : alu_rd;
//    // ==================================================
//    assign result = m_unit_ready ? m_unit_result : alu_result;
//    assign wb_reg_file = m_unit_ready ? m_unit_wr : ex_wb_reg_file;
//    assign wb_rd = m_unit_ready ? m_unit_dest : (pipeline_flush ? 5'b00000 : alu_rd);

    
    
    
    always@(posedge clk)begin
        wb_load_o <= wb_load_i;
    end

endmodule
