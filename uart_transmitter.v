`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 30.03.2026 21:03:29
// Design Name: 
// Module Name: uart_transmitter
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
 * Module: uart_tx_engine
 * Description: Serializes parallel data into standard asynchronous UART frames.
 * Generates start bits, dynamically configured parity, and programmable stop bits.
 */
module uart_transmitter #(
    parameter BAUD_W  = 16, // Bit-width of the baud rate divisor
    parameter FRAME_W = 8   // Bits per UART data frame
) (
    input  wire              clk,
    input  wire              rst_n,
    input  wire              cfg_en,
    input  wire              cfg_stop_bits, // 0 = 1 stop bit, 1 = 2 stop bits
    input  wire              cfg_par_en,    // Enable parity generation
    input  wire              cfg_par_mode,  // 0 = Odd, 1 = Even
    input  wire [BAUD_W-1:0] cfg_baud_div,
    
    output reg               txd_pin,       // Serial transmission line
    input  wire [FRAME_W-1:0] tx_data_in,   // Parallel data payload to send
    input  wire              tx_req,        // Trigger to begin transmission
    
    output reg               tx_rdy,        // High when ready to accept new data
    output reg               tx_active      // High when transmission is in progress
);

    // -------------------------------------------------------------------------
    // State Encoding
    // -------------------------------------------------------------------------
    localparam ST_TX_IDLE   = 3'd0;
    localparam ST_TX_START  = 3'd1;
    localparam ST_TX_DATA   = 3'd2;
    localparam ST_TX_PARITY = 3'd3;
    localparam ST_TX_STOP   = 3'd4;
    
    reg [2:0] tx_state;

    // -------------------------------------------------------------------------
    // Internal Registers
    // -------------------------------------------------------------------------
    reg [BAUD_W-1:0]  baud_timer;
    reg [3:0]         bit_idx;
    reg [1:0]         stop_idx;
    reg [FRAME_W-1:0] shift_reg;
    
    // Interface to parity generator
    reg  par_rst;
    reg  par_data_bit;
    reg  par_valid;
    wire par_computed_bit;

    // -------------------------------------------------------------------------
    // Single-Block FSM
    // -------------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tx_state     <= ST_TX_IDLE;
            txd_pin      <= 1'b1;
            tx_rdy       <= 1'b0;
            tx_active    <= 1'b0; // FIX (Bug 4): was 1'b1, causing a spurious one-cycle
                                  // busy signal after reset. uart_controller checks
                                  // tx_active in ST_WAIT before loading a new byte;
                                  // a false 1 suppressed the very first TX load and
                                  // corrupted pipelined timing after reset assertion.
            baud_timer   <= 0;
            bit_idx      <= 0;
            stop_idx     <= 0;
            shift_reg    <= 0;
            par_rst      <= 1'b0;
            par_data_bit <= 1'b0;
            par_valid    <= 1'b0;
        end else begin
            // Default pulse clears
            par_valid <= 1'b0;
            
            case (tx_state)
                ST_TX_IDLE: begin
                    txd_pin    <= 1'b1;
                    tx_active  <= 1'b0;
                    tx_rdy     <= 1'b0;
                    baud_timer <= 0;
                    bit_idx    <= 0;
                    stop_idx   <= 0;
                    par_rst    <= 1'b1; // Hold parity logic in reset
                    
                    if (tx_req && cfg_en) begin
                        shift_reg <= tx_data_in;
                        txd_pin   <= 1'b0; // Drive START bit
                        tx_active <= 1'b1;
                        par_rst   <= 1'b0; // Release parity reset
                        tx_state  <= ST_TX_START;
                    end
                end
                
                ST_TX_START: begin
                    if (baud_timer >= cfg_baud_div) begin
                        baud_timer   <= 0;
                        txd_pin      <= shift_reg[0];
                        par_data_bit <= shift_reg[0];
                        par_valid    <= 1'b1;
                        shift_reg    <= shift_reg >> 1;
                        bit_idx      <= bit_idx + 1;
                        tx_state     <= ST_TX_DATA;
                    end else begin
                        baud_timer <= baud_timer + 1;
                    end
                end
                
                ST_TX_DATA: begin
                    if (baud_timer >= cfg_baud_div) begin
                        baud_timer <= 0;
                        
                        if (bit_idx == FRAME_W) begin
                            if (cfg_par_en) begin
                                txd_pin  <= par_computed_bit;
                                tx_state <= ST_TX_PARITY;
                            end else begin
                                txd_pin  <= 1'b1; // Drive STOP bit
                                tx_state <= ST_TX_STOP;
                            end
                        end else begin
                            txd_pin      <= shift_reg[0];
                            par_data_bit <= shift_reg[0];
                            par_valid    <= 1'b1;
                            shift_reg    <= shift_reg >> 1;
                            bit_idx      <= bit_idx + 1;
                        end
                    end else begin
                        baud_timer <= baud_timer + 1;
                    end
                end
                
                ST_TX_PARITY: begin
                    if (baud_timer >= cfg_baud_div) begin
                        baud_timer <= 0;
                        txd_pin    <= 1'b1; // Drive STOP bit
                        tx_state   <= ST_TX_STOP;
                    end else begin
                        baud_timer <= baud_timer + 1;
                    end
                end
                
                ST_TX_STOP: begin
                    if (baud_timer >= cfg_baud_div) begin
                        baud_timer <= 0;
                        stop_idx   <= stop_idx + 1;
                        
                        // Check if required number of stop bits have been sent
                        if (stop_idx == {1'b0, cfg_stop_bits}) begin
                            tx_rdy    <= 1'b1;
                            tx_active <= 1'b0;
                            tx_state  <= ST_TX_IDLE;
                        end
                    end else begin
                        baud_timer <= baud_timer + 1;
                    end
                end
                
                default: begin
                    tx_state <= ST_TX_IDLE;
                end
            endcase
        end
    end

    // -------------------------------------------------------------------------
    // Parity Generator Instantiation
    // -------------------------------------------------------------------------
    uart_parity_bit_compute parity_calc_inst (
        .clk          (clk),
        .rst_n        (rst_n),
        .sync_clr     (par_rst),
        .din_bit      (par_data_bit),
        .bit_valid    (par_valid),
        .cfg_even_par (cfg_par_mode),
        .parity_out   (par_computed_bit)
    );

endmodule

`default_nettype wire
