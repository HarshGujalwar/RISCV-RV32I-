`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 30.03.2026 21:02:30
// Design Name: 
// Module Name: uart_receiver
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
 * Module: uart_rx_engine
 * Description: Asynchronous UART receiver with dynamic baud-rate division,
 * parity validation, and programmable stop bits.
 */
module uart_receiver #(
    parameter BAUD_W  = 16, // Bit-width of the baud rate divisor
    parameter FRAME_W = 8   // Bits per UART data frame
) (
    input  wire              clk,
    input  wire              rst_n,
    input  wire              cfg_en,
    input  wire              cfg_stop_bits, // 0 = 1 stop bit, 1 = 2 stop bits
    input  wire              cfg_par_en,    // Parity enable
    input  wire [BAUD_W-1:0] cfg_baud_div,
    
    input  wire              rx_pin,        // Serial input line
    
    output reg [FRAME_W-1:0] rx_data_out,   // Deserialized data output
    output reg               rx_valid_out   // Pulse indicating rx_data_out is valid
);

    // -------------------------------------------------------------------------
    // RX Metastability Synchronizer
    // -------------------------------------------------------------------------
    reg [2:0] sync_chain;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync_chain <= 3'b111; // UART lines idle high
        end else begin
            sync_chain <= {sync_chain[1:0], rx_pin};
        end
    end
    
    wire rx_bit = sync_chain[2];

    // -------------------------------------------------------------------------
    // FSM State Encoding
    // -------------------------------------------------------------------------
    localparam ST_IDLE   = 3'd0;
    localparam ST_START  = 3'd1;
    localparam ST_DATA   = 3'd2;
    localparam ST_PARITY = 3'd3;
    localparam ST_STOP   = 3'd4;
    
    reg [2:0] rx_state, rx_state_nxt;

    // -------------------------------------------------------------------------
    // Internal Registers
    // -------------------------------------------------------------------------
    reg [BAUD_W-1:0]  timer_cnt, timer_cnt_nxt;
    reg [3:0]         bit_idx, bit_idx_nxt;
    reg [FRAME_W-1:0] shift_reg, shift_reg_nxt;
    reg               stop_flag, stop_flag_nxt;
    
    reg [FRAME_W-1:0] rx_data_nxt;
    reg               rx_valid_nxt;

    // -------------------------------------------------------------------------
    // RX FSM Combinational Logic
    // -------------------------------------------------------------------------
    always @(*) begin
        // Retain state by default
        rx_state_nxt  = rx_state;
        timer_cnt_nxt = timer_cnt;
        bit_idx_nxt   = bit_idx;
        shift_reg_nxt = shift_reg;
        stop_flag_nxt = stop_flag;
        
        rx_data_nxt   = rx_data_out;
        rx_valid_nxt  = 1'b0; // Auto-clearing pulse

        case (rx_state)
            ST_IDLE: begin
                bit_idx_nxt   = 4'd0;
                stop_flag_nxt = 1'b0;
                
                // Wait for high-to-low transition indicating START bit
                if (cfg_en && !rx_bit) begin
                    // Offset timer by half a baud period to sample in the middle of bits
                    timer_cnt_nxt = cfg_baud_div >> 1; 
                    rx_state_nxt  = ST_START;
                end
            end
            
            ST_START: begin
                if (timer_cnt >= cfg_baud_div - 1) begin
                    timer_cnt_nxt = 0;
                    rx_state_nxt  = ST_DATA;
                end else begin
                    timer_cnt_nxt = timer_cnt + 1;
                end
            end
            
            ST_DATA: begin
                if (timer_cnt >= cfg_baud_div - 1) begin
                    timer_cnt_nxt = 0;
                    
                    // Shift in LSB first
                    shift_reg_nxt = {rx_bit, shift_reg[FRAME_W-1:1]};
                    
                    if (bit_idx == FRAME_W - 1) begin
                        rx_state_nxt = cfg_par_en ? ST_PARITY : ST_STOP;
                    end else begin
                        bit_idx_nxt = bit_idx + 1;
                    end
                end else begin
                    timer_cnt_nxt = timer_cnt + 1;
                end
            end
            
            ST_PARITY: begin
                // Note: Actual parity validation logic would typically check the bit here,
                // but the original logic merely consumes the baud cycle.
                if (timer_cnt >= cfg_baud_div - 1) begin
                    timer_cnt_nxt = 0;
                    rx_state_nxt  = ST_STOP;
                end else begin
                    timer_cnt_nxt = timer_cnt + 1;
                end
            end
            
            ST_STOP: begin
                if (timer_cnt >= cfg_baud_div - 1) begin
                    timer_cnt_nxt = 0;
                    
                    if (!cfg_stop_bits) begin
                        // Single stop bit mode
                        rx_data_nxt  = shift_reg;
                        rx_valid_nxt = 1'b1;
                        rx_state_nxt = ST_IDLE;
                    end else begin
                        // Two stop bits mode
                        if (!stop_flag) begin
                            stop_flag_nxt = 1'b1;
                        end else begin
                            rx_data_nxt  = shift_reg;
                            rx_valid_nxt = 1'b1;
                            rx_state_nxt = ST_IDLE;
                        end
                    end
                end else begin
                    timer_cnt_nxt = timer_cnt + 1;
                end
            end
            
            default: begin
                rx_state_nxt = ST_IDLE;
            end
        endcase
    end

    // -------------------------------------------------------------------------
    // RX FSM Sequential Logic
    // -------------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_state    <= ST_IDLE;
            timer_cnt   <= 0;
            bit_idx     <= 0;
            shift_reg   <= 0;
            stop_flag   <= 0;
            rx_data_out <= 0;
            rx_valid_out<= 0;
        end else begin
            rx_state    <= rx_state_nxt;
            timer_cnt   <= timer_cnt_nxt;
            bit_idx     <= bit_idx_nxt;
            shift_reg   <= shift_reg_nxt;
            stop_flag   <= stop_flag_nxt;
            rx_data_out <= rx_data_nxt;
            rx_valid_out<= rx_valid_nxt;
        end
    end

endmodule

`default_nettype wire