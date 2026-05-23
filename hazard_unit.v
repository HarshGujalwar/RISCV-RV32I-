`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.03.2026 18:57:47
// Design Name: 
// Module Name: hazard_unit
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

module hazard_unit(
    input [4:0] id_rs1,
    input [4:0] id_rs2,
    input [6:0] opcode,
    input [4:0] ex_rd,
    input ex_load_inst,
    input jump_branch_taken,
    input csr_branch_req, 
    input irq_req,  

    input invalid_inst,
    input stall,
    input mem_read_write,

    (* keep = "true", mark_debug = "true" *) output reg if_id_pipeline_flush,
    (* keep = "true", mark_debug = "true" *) output reg if_id_pipeline_en,
    (* keep = "true", mark_debug = "true" *) output reg id_ex_pipeline_flush,
    (* keep = "true", mark_debug = "true" *) output reg id_ex_pipeline_en,
    (* keep = "true", mark_debug = "true" *) output reg ex_mem_pipeline_flush,
    
    output reg ex_mem_pipeline_en, // <--- ADDED NEW PORT
    
    (* keep = "true", mark_debug = "true" *) output reg mem_wb_pipeline_en,
    (* keep = "true", mark_debug = "true" *) output reg pc_en,
    (* keep = "true", mark_debug = "true" *) output reg load_stall
);

    wire id_rs1_used;
    wire id_rs2_used;
    wire rs1_hazard;
    wire rs2_hazard;
    wire load_hazard;

    assign id_rs2_used  = (opcode == `OPCODE_RTYPE ||
                           opcode == `OPCODE_STYPE ||
                           opcode == `OPCODE_BTYPE);

    assign id_rs1_used  = (opcode == `OPCODE_ITYPE ||
                           opcode == `OPCODE_ILOAD ||
                           opcode == `OPCODE_IJALR) || id_rs2_used;

    assign rs1_hazard = id_rs1_used && (id_rs1 == ex_rd);
    assign rs2_hazard = id_rs2_used && (id_rs2 == ex_rd);
    assign load_hazard = ex_load_inst && (ex_rd != 5'b0) &&
                         (rs1_hazard || rs2_hazard);

    always @(*) begin
        // Defaults
        if_id_pipeline_flush  = 0;
        if_id_pipeline_en     = 1;
        id_ex_pipeline_flush  = 0;
        id_ex_pipeline_en     = 1;
        ex_mem_pipeline_flush = 0;
        ex_mem_pipeline_en    = 1; // <--- DEFAULT TO 1
        mem_wb_pipeline_en    = 1;
        pc_en                 = 1;
        load_stall            = 0;

        if (mem_read_write) begin
//            if_id_pipeline_en  = 0;
//            id_ex_pipeline_en  = 0;
            ex_mem_pipeline_en = 0; // <--- FREEZE EX/MEM
//            mem_wb_pipeline_en = 0; // <--- FREEZE MEM/WB
//            pc_en              = 0;
            if_id_pipeline_en = 1'b0;
            id_ex_pipeline_en = 1'b0;
            pc_en = 1'b0;
            ex_mem_pipeline_flush = 1'b0;
            mem_wb_pipeline_en = 1'b0;
        end// 1. CSR BRANCH (HIGHEST PRIORITY)
//        else if (csr_branch_req || irq_req) begin
////            if_id_pipeline_flush = 1;
////            id_ex_pipeline_flush = 1;
////            ex_mem_pipeline_flush = 1;
//            if_id_pipeline_flush = 1'b1;
//            if_id_pipeline_en = 1'b0;
//            id_ex_pipeline_flush = 1'b1;

//        end
        // 2. Normal Branch / Jump
        else if (jump_branch_taken) begin
            if_id_pipeline_flush = 1;
            if_id_pipeline_en = 1'b0;
            id_ex_pipeline_flush = 1;
        end
        // 3. Load-use hazard
        else if (load_hazard) begin
            if_id_pipeline_en    = 0;
            id_ex_pipeline_flush = 1;
            pc_en                = 0;
            load_stall           = 1;
        end
        // 4. Memory stall (AXI busy)

        // 5. External stall (M-unit busy)
        else if (stall) begin
            if_id_pipeline_en = 0;
            id_ex_pipeline_en = 0;
            pc_en             = 0;
        end
//        else if (invalid_inst) begin
//            id_ex_pipeline_flush = 1'b1;
//        end
       
    end
endmodule