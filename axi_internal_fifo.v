`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 30.03.2026 20:26:11
// Design Name: 
// Module Name: axi_internal_fifo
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


`include "axi_uart.vh"
`include "axi_uart_defines.vh"

`default_nettype none

/*
 * Module: uart_axi_fifo_buffer
 * Description: An AXI-compatible FIFO memory buffer for bridging data streams.
 * Can be instantiated as either an RX (UART to AXI) or TX (AXI to UART) buffer.
 */
module axi_internal_fifo #(
    parameter MEM_DEPTH  = 16,     // Capacity of the FIFO
    parameter WORD_WIDTH = 8,      // Bit-width of each data word
    parameter PTR_WIDTH  = 4,      // Bit-width for the memory pointers
    parameter CFG_FLAGS  = 3'b111  // Status flags configuration: {load, full, available_space}
) (
    input  wire                   clk,      // System clock
    input  wire                   rst_n,    // Asynchronous reset (active-low)
    input  wire                   sw_rst,   // Synchronous reset (active-high)
    
    input  wire                   wr_en,    // Write enable (Push)
    input  wire                   rd_en,    // Read enable (Pull)
    input  wire  [WORD_WIDTH-1:0] din,      // Data input
    output wire  [WORD_WIDTH-1:0] dout,     // Data output
    
    output reg   [PTR_WIDTH + (CFG_FLAGS[0]?1:0) + (CFG_FLAGS[1]?1:0) + (CFG_FLAGS[2]?1:0) : 0] status_flags 
);

    // Internal constants
    localparam THRESHOLD_LIMIT = 90; // Empty space threshold limit
    
    // Internal registers
    reg [PTR_WIDTH:0]   free_count;
    reg [PTR_WIDTH:0]   used_count;
    reg [PTR_WIDTH-1:0] read_ptr;
    reg [PTR_WIDTH-1:0] write_ptr;
    reg [MEM_DEPTH-1:0] validity_map;
    
    (* ram_style = "registers" *) (* keep = "true" *) (* mark_debug = "true" *) reg [WORD_WIDTH-1:0] memory_array [0:MEM_DEPTH-1];

    // Core pointer and counter management
    always @(posedge clk or negedge rst_n) begin : pointer_control
        if (!rst_n) begin
            read_ptr     <= 0;
            write_ptr    <= 0;
            used_count   <= 0;
            free_count   <= MEM_DEPTH[PTR_WIDTH:0];
            validity_map <= 0;
        end else if (sw_rst) begin
            read_ptr     <= 0;
            write_ptr    <= 0;
            used_count   <= 0;
            free_count   <= MEM_DEPTH[PTR_WIDTH:0];
            validity_map <= 0;
        end else begin
            // Handle simultaneous Read & Write
            if (wr_en && rd_en) begin
                if (!validity_map[write_ptr] && !validity_map[read_ptr]) begin
                    // Empty state -> Act as write-only
                    write_ptr               <= write_ptr + 1;
                    used_count              <= used_count + 1;
                    free_count              <= free_count - 1;
                    validity_map[write_ptr] <= 1'b1;
                end else if (!validity_map[write_ptr] && validity_map[read_ptr]) begin
                    // Normal concurrent read and write
                    read_ptr                <= read_ptr + 1;
                    write_ptr               <= write_ptr + 1;
                    validity_map[read_ptr]  <= 1'b0;
                    validity_map[write_ptr] <= 1'b1;
                end else if (validity_map[write_ptr] && !validity_map[read_ptr]) begin
                    // Invalid/Fault state -> Reset pointers
                    read_ptr     <= 0;
                    write_ptr    <= 0;
                    used_count   <= 0;
                    free_count   <= MEM_DEPTH[PTR_WIDTH:0];
                end else if (validity_map[write_ptr] && validity_map[read_ptr]) begin
                    // Full state -> Overwrite data and read
                    read_ptr  <= read_ptr + 1;
                    write_ptr <= write_ptr + 1;
                end
            // Handle Write-only
            end else if (wr_en) begin
                if (validity_map[write_ptr]) begin
                    // FIFO full -> Data overwrite
                    read_ptr  <= read_ptr + 1;
                    write_ptr <= write_ptr + 1;
                end else begin
                    // Normal write
                    write_ptr               <= write_ptr + 1;
                    used_count              <= used_count + 1;
                    free_count              <= free_count - 1;
                    validity_map[write_ptr] <= 1'b1;
                end
            // Handle Read-only
            end else if (rd_en) begin
                if (validity_map[read_ptr]) begin
                    // Normal read
                    read_ptr               <= read_ptr + 1;
                    used_count             <= used_count - 1;
                    free_count             <= free_count + 1;
                    validity_map[read_ptr] <= 1'b0;
                end
            end
        end
    end

    // Memory array write access
    always @(posedge clk) begin : write_data
        if (wr_en) begin
            if (rd_en || !validity_map[write_ptr]) begin
                memory_array[write_ptr] <= din;
            end
        end
    end

    // Data output assignment -> Masks output if current read pointer is invalid
    assign dout = {WORD_WIDTH{validity_map[read_ptr]}} & memory_array[read_ptr];

    // Status flags logic
    wire flag_full = used_count[PTR_WIDTH];
    wire flag_load = validity_map[read_ptr];
    reg  flag_avail_space;

    // FIX (Bug 3): THRESHOLD_LIMIT[PTR_WIDTH:0] truncated the integer 90 to its
    // lower PTR_WIDTH+1 bits. For PTR_WIDTH=2 (FIFO depth 4), 90[2:0] = 2'b010 = 2.
    // The comparison free_count >= 2 was always true for a depth-4 FIFO, making
    // flag_avail_space a permanent 1 with no real threshold function.
    // Fix: compute an actual threshold count from the percentage at elaboration time.
    localparam THRESHOLD_COUNT = (MEM_DEPTH * THRESHOLD_LIMIT) / 100; // e.g. (4*90)/100 = 3
    
    // Available space flag tracking
    always @(posedge clk or negedge rst_n) begin : avail_space_tracker
        if (!rst_n) begin
            flag_avail_space <= 1'b1;
        end else if (sw_rst) begin
            flag_avail_space <= 1'b1;
        end else begin
            if (free_count >= THRESHOLD_COUNT[PTR_WIDTH:0])
                flag_avail_space <= 1'b1;
            else
                flag_avail_space <= 1'b0;
        end
    end

    // FIX (Bug 2): The original code used 'assign' statements inside a 'generate
    // case' block. This is valid SystemVerilog but many synthesis tools (including
    // some Vivado versions) either warn or mis-elaborate it, leaving status_flags
    // as a constant zero or producing width mismatches in the netlist.
    // Fix: use a plain combinational always block instead, which all tools handle.
    always @(*) begin
        case (CFG_FLAGS)
            3'b000: status_flags = free_count;
            3'b001: status_flags = {flag_avail_space, free_count};
            3'b010: status_flags = {flag_full, free_count};
            3'b011: status_flags = {flag_full, flag_avail_space, free_count};
            3'b100: status_flags = {flag_load, free_count};
            3'b101: status_flags = {flag_load, flag_avail_space, free_count};
            3'b110: status_flags = {flag_load, flag_full, free_count};
            3'b111: status_flags = {flag_load, flag_full, flag_avail_space, free_count};
            default: status_flags = free_count;
        endcase
    end

endmodule // uart_axi_fifo_buffer

`default_nettype wire
