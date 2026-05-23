`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03/12/2026 09:17:06 PM
// Design Name: 
// Module Name: csr_module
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

//-----------------------------------------------------------------
// riscv_csr.v (Instruction Decode & Interface)
//-----------------------------------------------------------------

`define OP_SYSTEM  7'b1110011

module csr_pipeline (
    input  wire        clk_i,
    input  wire        rst_i,

    // --- Execute Stage Inputs (From Core) ---
    input  wire        valid_i,
    input  wire [31:0] inst_i,
    input  wire [31:0] rs1_data_i, // Value from integer register file
    
    // --- Execute Stage Outputs (To Core) ---
    (* keep = "true", mark_debug = "true" *) output wire [31:0] csr_rdata_o,      // The original CSR value (goes to 'rd')
    (* keep = "true", mark_debug = "true" *) output wire [31:0] csr_wdata_calc_o, // The new value to send to Writeback
    (* keep = "true", mark_debug = "true" *) output wire        csr_is_mret_o,    // Tells core this is an MRET
    (* keep = "true", mark_debug = "true" *) output wire        csr_is_ecall_o,   // Tells core this is an ECALL

    // --- Writeback Stage Inputs (From Core) ---
    input  wire        wb_csr_we_i,
    input  wire [11:0] wb_csr_addr_i,
    input  wire [31:0] wb_csr_wdata_i,
    input  wire        wb_trap_req_i,
    input  wire [31:0] wb_trap_cause_i,
    input  wire [31:0] wb_trap_pc_i,
    input  wire        wb_mret_req_i,
    input  wire        inst_retire_i,

    // --- Branch Outputs (To Core PC) ---
    (* keep = "true", mark_debug = "true" *) output wire        branch_req_o,
    (* keep = "true", mark_debug = "true" *) output wire [31:0] branch_target_o,
    
    // --- Interrupt Inputs from Peripherals ---
    input  wire        gpio_irq_i,
    input  wire        uart_irq_i,
    input  wire        timer_irq_i,
    input  wire        chacha_irq_i,

    // --- Interrupt Outputs to Core Pipeline ---
    (* keep = "true", mark_debug = "true" *) output wire        irq_req_o,
    (* keep = "true", mark_debug = "true" *) output wire [31:0] irq_cause_o
);

    // Decode instruction fields
    wire [6:0]  opcode = inst_i[6:0];
    wire [2:0]  funct3 = inst_i[14:12];
    wire [11:0] csr_id = inst_i[31:20];
    wire [4:0]  rs1_id = inst_i[19:15];

    // Decode flags
    wire is_system = valid_i && (opcode == `OP_SYSTEM);
    wire is_csr    = is_system && (funct3 != 3'b000);

    assign csr_is_mret_o  = is_system && (funct3 == 3'b000) && (inst_i[31:20] == 12'h302);
    assign csr_is_ecall_o = is_system && (funct3 == 3'b000) && (inst_i[31:20] == 12'h000);

    // Operand formatting (Immediate vs Register)
    wire        is_imm  = funct3[2];
    wire [31:0] operand = is_imm ? {27'b0, rs1_id} : rs1_data_i;

    // Regfile Read Port
    wire [31:0] current_csr_data;
    assign csr_rdata_o = current_csr_data;

    // CSR ALU (Calculate the new value)
    reg [31:0] next_csr_data;

    always @(*) begin
        if (is_csr) begin
            case (funct3[1:0])
                2'b01: next_csr_data = operand;                         // CSRRW / CSRRWI
                2'b10: next_csr_data = current_csr_data | operand;      // CSRRS / CSRRSI
                2'b11: next_csr_data = current_csr_data & ~operand;     // CSRRC / CSRRCI
                default: next_csr_data = current_csr_data;
            endcase
        end else begin
            next_csr_data = 32'b0;
        end
    end
    
    assign csr_wdata_calc_o = next_csr_data;



    // Instantiate the Register File
    csr_regfile u_csrfile (
        .clk_i(clk_i),
        .rst_i(rst_i),

        .csr_ren_i(is_csr),
        .csr_raddr_i(csr_id),
        .csr_rdata_o(current_csr_data),

        .csr_we_i(wb_csr_we_i),
        .csr_waddr_i(wb_csr_addr_i),
        .csr_wdata_i(wb_csr_wdata_i),
        .inst_retire_i(inst_retire_i),

        .trap_req_i(wb_trap_req_i),
        .trap_cause_i(wb_trap_cause_i),
        .trap_pc_i(wb_trap_pc_i),
        .mret_i(wb_mret_req_i),

        .csr_branch_o(branch_req_o),
        .csr_target_o(branch_target_o),
        
        // Connect the new IRQ signals
        .gpio_irq_i(gpio_irq_i),
        .uart_irq_i(uart_irq_i),
        .timer_irq_i(timer_irq_i),
        .chacha_irq_i(chacha_irq_i),
        .irq_req_o(irq_req_o),
        .irq_cause_o(irq_cause_o)
    );

endmodule