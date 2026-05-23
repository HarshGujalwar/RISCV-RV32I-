`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 30.03.2026 21:04:20
// Design Name: 
// Module Name: uart_parity_bit_compute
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


`default_nettype none

/*
 * Module: uart_parity_generator
 * Description: Dynamically computes the parity bit (odd or even) for UART serial 
 * transmission and reception. Evaluates the data stream sequentially bit-by-bit.
 */
module uart_parity_bit_compute (
    input  wire clk,          // System clock
    input  wire rst_n,        // Asynchronous active-low reset
    input  wire sync_clr,     // Synchronous clear (soft reset)
    
    input  wire din_bit,      // Current bit from the data stream
    input  wire bit_valid,    // High when din_bit is valid to be sampled
    input  wire cfg_even_par, // Configuration: 1 = Even Parity, 0 = Odd Parity
    
    output wire parity_out    // Computed parity result
);

    // Internal accumulator for the sequential parity state
    reg parity_accum;

    /*
     * Sequential Logic:
     * Instead of conditionally toggling, we use an XOR-based accumulator.
     * XORing the accumulator with the input bit naturally calculates even parity.
     */
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            parity_accum <= 1'b0;
        end else if (sync_clr) begin
            parity_accum <= 1'b0;
        end else if (bit_valid) begin
            parity_accum <= parity_accum ^ din_bit;
        end
    end

    /*
     * Combinational Output:
     * If cfg_even_par == 1 (Even), parity_out = parity_accum ^ 0 = parity_accum
     * If cfg_even_par == 0 (Odd),  parity_out = parity_accum ^ 1 = ~parity_accum
     */
    assign parity_out = parity_accum ^ (!cfg_even_par);

endmodule // uart_parity_generator

`default_nettype wire
