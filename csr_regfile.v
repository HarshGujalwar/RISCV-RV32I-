`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03/14/2026 06:17:41 PM
// Design Name: 
// Module Name: csr_regfile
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


(* KEEP_HIERARCHY = "TRUE" *)

`define MSTATUS_MIE  3
`define MSTATUS_MPIE 7

module csr_regfile (
    input  wire        clk_i,
    input  wire        rst_i,

    // --- Execute Stage (Read) ---
    input  wire        csr_ren_i,
    input  wire [11:0] csr_raddr_i,
    output reg  [31:0] csr_rdata_o,

    // --- Writeback Stage (Write) ---
    input  wire        csr_we_i,
    input  wire [11:0] csr_waddr_i,
    input  wire [31:0] csr_wdata_i,

    // --- Performance Counters ---
    input  wire        inst_retire_i,

    // --- Trap & Return Interface (from Writeback Stage) ---
    input  wire        trap_req_i,    // Trigger an exception/interrupt
    input  wire [31:0] trap_cause_i,  // The exception code for mcause
    input  wire [31:0] trap_pc_i,     // The faulting instruction PC for mepc
    input  wire        mret_i,        // MRET instruction committing

    // --- Branch Redirection (To IF Stage) ---
    output reg         csr_branch_o,
    output reg  [31:0] csr_target_o,
    
    // --- External Hardware Interrupts (From AXI Peripherals) ---
    input  wire        gpio_irq_i,
    input  wire        uart_irq_i,
    input  wire        timer_irq_i,
    input  wire        chacha_irq_i,

    // --- Asynchronous Interrupt Request (To CPU Pipeline Controller) ---
    output wire        irq_req_o,
    output reg  [31:0] irq_cause_o
);

    // Physical CSR Registers
    (* mark_debug = "true" *) reg [31:0] csr_mcycle_q;
    (* mark_debug = "true" *) reg [31:0] csr_mcycleh_q;
    (* mark_debug = "true" *) reg [31:0] csr_minstret_q;
    (* mark_debug = "true" *) reg [31:0] csr_minstreth_q;
    (* mark_debug = "true" *) reg [31:0] csr_mstatus_q;
    (* mark_debug = "true" *) reg [31:0] csr_mtvec_q;
    (* mark_debug = "true" *) reg [31:0] csr_mepc_q;
    (* mark_debug = "true" *) reg [31:0] csr_mcause_q;
    (* mark_debug = "true" *) reg [31:0] csr_mie_q;     // Machine Interrupt Enable

    // MIP Wire (Live status of incoming peripheral IRQ lines)
    wire [31:0] csr_mip_w;
    assign csr_mip_w[15:0]  = 16'b0;
    assign csr_mip_w[16]    = gpio_irq_i;
    assign csr_mip_w[17]    = uart_irq_i;
    assign csr_mip_w[18]    = timer_irq_i;
    assign csr_mip_w[19]    = chacha_irq_i;
    assign csr_mip_w[31:20] = 12'b0;

  
  
    // CSR Read Port (Combinational)
    always @(*) begin
        if (csr_ren_i) begin
            case (csr_raddr_i)
                12'hB00: csr_rdata_o = csr_mcycle_q;
                12'hB80: csr_rdata_o = csr_mcycleh_q;    // Read mcycleh
                12'hB02: csr_rdata_o = csr_minstret_q;
                12'hB82: csr_rdata_o = csr_minstreth_q;  // Read minstreth
                12'h300: csr_rdata_o = csr_mstatus_q;
                12'h304: csr_rdata_o = csr_mie_q;        // Read MIE
                12'h305: csr_rdata_o = csr_mtvec_q;
                12'h341: csr_rdata_o = csr_mepc_q;
                12'h342: csr_rdata_o = csr_mcause_q;
                12'h344: csr_rdata_o = csr_mip_w;        // Read MIP
                default: csr_rdata_o = 32'b0;
            endcase
        end else begin
            csr_rdata_o = 32'b0;
        end
    end

   
   
    // Hardware Branch Logic (Combinational)
    always @(*) begin
        csr_branch_o = 1'b0;
        csr_target_o = 32'b0;

        if (trap_req_i) begin
            csr_branch_o = 1'b1;
            csr_target_o = csr_mtvec_q;
        end else if (mret_i) begin
            csr_branch_o = 1'b1;
            csr_target_o = csr_mepc_q + 4; //Update : Return Next PC
            //csr_target_o = csr_mepc_q;
        end
    end



    // CSR Write Port & Traps (Sequential)
    always @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            csr_mcycle_q    <= 32'b0;
            csr_mcycleh_q   <= 32'b0;
            csr_minstret_q  <= 32'b0;
            csr_minstreth_q <= 32'b0;
            csr_mstatus_q   <= 32'b0;
            csr_mtvec_q     <= 32'b0;
            csr_mepc_q      <= 32'b0;
            csr_mcause_q    <= 32'b0;
            csr_mie_q       <= 32'b0; // Reset MIE
        end else begin
            // 1. Hardware Counter Increments
            csr_mcycle_q <= csr_mcycle_q + 32'd1;
            if (csr_mcycle_q == 32'hFFFFFFFF) begin
                csr_mcycleh_q <= csr_mcycleh_q + 32'd1;
            end

            if (inst_retire_i) begin
                csr_minstret_q <= csr_minstret_q + 32'd1;
                if (csr_minstret_q == 32'hFFFFFFFF) begin
                    csr_minstreth_q <= csr_minstreth_q + 32'd1;
                end
            end

            // 2. Traps take the highest priority
            if (trap_req_i) begin
                csr_mepc_q   <= trap_pc_i;
                csr_mcause_q <= trap_cause_i;
                
                // Disable interrupts & save state
                csr_mstatus_q[`MSTATUS_MPIE] <= csr_mstatus_q[`MSTATUS_MIE];
                csr_mstatus_q[`MSTATUS_MIE]  <= 1'b0; 

            // 3. MRET returns from trap
            end else if (mret_i) begin
                // Restore interrupt state
                csr_mstatus_q[`MSTATUS_MIE]  <= csr_mstatus_q[`MSTATUS_MPIE];
                csr_mstatus_q[`MSTATUS_MPIE] <= 1'b0;

            // 4. Software CSR Writes
            end else if (csr_we_i) begin
                case (csr_waddr_i)
                    12'hB00: csr_mcycle_q    <= csr_wdata_i;
                    12'hB80: csr_mcycleh_q   <= csr_wdata_i;
                    12'hB02: csr_minstret_q  <= csr_wdata_i;
                    12'hB82: csr_minstreth_q <= csr_wdata_i;
                    12'h300: csr_mstatus_q   <= csr_wdata_i;
                    12'h304: csr_mie_q       <= csr_wdata_i; // Write MIE
                    12'h305: csr_mtvec_q     <= csr_wdata_i;
                    12'h341: csr_mepc_q      <= csr_wdata_i;
                    12'h342: csr_mcause_q    <= csr_wdata_i;
                    default: ; 
                endcase
            end
        end
    end



    // Asynchronous Interrupt Evaluation
    wire [31:0] active_interrupts = csr_mip_w & csr_mie_q;

    // Trigger an IRQ to the core if MIE is 1 and an unmasked interrupt is pending
    assign irq_req_o = csr_mstatus_q[`MSTATUS_MIE] && (|active_interrupts);

    // Priority Encoder: Decide which mcause to generate if multiple IRQs fire
    // RISC-V async interrupts have the MSB (bit 31) set to 1.
    always @(*) begin
        irq_cause_o = 32'b0;
        if      (active_interrupts[18]) irq_cause_o = 32'h8000_0012; // Timer (Highest Priority)
        else if (active_interrupts[17]) irq_cause_o = 32'h8000_0011; // UART
        else if (active_interrupts[19]) irq_cause_o = 32'h8000_0013; // ChaCha20
        else if (active_interrupts[16]) irq_cause_o = 32'h8000_0010; // GPIO (Lowest Priority)
    end

endmodule
