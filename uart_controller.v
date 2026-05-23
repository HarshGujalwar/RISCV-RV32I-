`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 30.03.2026 20:25:02
// Design Name: 
// Module Name: uart_controller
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
 * Module: uart_core_manager
 * Description: Main controller interfacing the external UART PHY (transmitter/receiver) 
 * with the internal data FIFOs. Manages flow control and configuration routing.
 */
module uart_controller #(
    parameter FRAME_W = 8,  // Bit-width of UART data frame
    parameter REG_W   = 32, // Bit-width of system registers
    parameter BAUD_W  = 16  // Bit-width of baud rate divider
) (
    // System Control
    input  wire              sys_clk,
    input  wire              sys_rst_n,

    // UART Configuration
    input  wire              cfg_en,
    input  wire              cfg_stop_bit,
    input  wire              cfg_par_en,
    input  wire              cfg_par_mod,
    input  wire [BAUD_W-1:0] cfg_baud_div,

    // External Physical Interface
    input  wire              rxd_pin,
    output wire              txd_pin,

    // RX FIFO Interface
    output wire [FRAME_W-1:0] fifo_rx_data,
    output wire               fifo_rx_push,

    // TX FIFO Interface
    input  wire               fifo_tx_valid,
    input  wire [FRAME_W-1:0] fifo_tx_data,
    output wire               fifo_tx_pop
);

    // Internal bridging nets
    wire               txd_net;
    wire [FRAME_W-1:0] rxd_net;
    wire               rx_push_net;
    
    wire               tx_rdy;
    (* keep = "true" *)wire               tx_active;

    // Registers for FSM outputs
    reg                tx_pop_reg, tx_pop_nxt;
    reg  [FRAME_W-1:0] tx_dat_reg, tx_dat_nxt;
    reg                tx_req_reg, tx_req_nxt;

    // TX Control FSM States
    localparam ST_INIT = 2'd0;
    localparam ST_WAIT = 2'd1;
    localparam ST_XMIT = 2'd2;
    
    reg [1:0] ctrl_st, ctrl_st_nxt;

    // TX Dispatcher FSM - Combinational Logic
    always @(*) begin
        // Retain current values by default
        tx_dat_nxt  = tx_dat_reg;
        tx_req_nxt  = tx_req_reg;
        tx_pop_nxt  = tx_pop_reg;
        ctrl_st_nxt = ctrl_st;

        if (ctrl_st == ST_INIT) begin
            tx_dat_nxt  = {FRAME_W{1'b0}};
            tx_req_nxt  = 1'b0;
            tx_pop_nxt  = 1'b0;
            ctrl_st_nxt = ST_WAIT;
            
        end else if (ctrl_st == ST_WAIT) begin
            // Check if there is data to send and the transmitter is free
            if (fifo_tx_valid && !tx_active) begin
                tx_dat_nxt  = fifo_tx_data;
                tx_req_nxt  = 1'b1;
                tx_pop_nxt  = 1'b1;
                ctrl_st_nxt = ST_XMIT;
            end
            
        end else if (ctrl_st == ST_XMIT) begin
            // Return to wait state if transmitter signals ready
            if (tx_rdy) begin
                ctrl_st_nxt = ST_WAIT;
            end
            // Drop send request once transmitter accepts it (becomes busy)
            if (tx_active) begin
                tx_req_nxt = 1'b0;
            end
            // Always drop the FIFO pop signal after one cycle
            tx_pop_nxt = 1'b0;
            
        end else begin
            // Fault recovery
            tx_dat_nxt  = {FRAME_W{1'b0}};
            tx_req_nxt  = 1'b0;
            tx_pop_nxt  = 1'b0;
            ctrl_st_nxt = ST_INIT;
        end
    end

    // TX Dispatcher FSM - Sequential Logic
    always @(posedge sys_clk or negedge sys_rst_n) begin
        if (!sys_rst_n) begin
            tx_dat_reg <= {FRAME_W{1'b0}};
            tx_req_reg <= 1'b0;
            tx_pop_reg <= 1'b0;
            ctrl_st    <= ST_INIT;
        end else begin
            tx_dat_reg <= tx_dat_nxt;
            tx_req_reg <= tx_req_nxt;
            tx_pop_reg <= tx_pop_nxt;
            ctrl_st    <= ctrl_st_nxt;
        end
    end

    uart_receiver #(
        .FRAME_W (FRAME_W),
        .BAUD_W  (BAUD_W)
    ) rx_engine (
        .clk           (sys_clk),
        .rst_n         (sys_rst_n),
        .cfg_en        (cfg_en),
        .cfg_stop_bits (cfg_stop_bit),
        .cfg_par_en    (cfg_par_en),
        .cfg_baud_div  (cfg_baud_div),
        .rx_pin        (rxd_pin),
        .rx_data_out   (rxd_net),
        .rx_valid_out  (rx_push_net)
    );

    uart_transmitter #(
        .FRAME_W (FRAME_W),
        .BAUD_W  (BAUD_W)
    ) tx_engine (
        .clk               (sys_clk),
        .rst_n             (sys_rst_n),
        .cfg_en            (cfg_en),
        .cfg_stop_bits     (cfg_stop_bit),
        .cfg_par_en        (cfg_par_en),
        .cfg_par_mode      (cfg_par_mod),
        .cfg_baud_div      (cfg_baud_div),
        .txd_pin           (txd_net),
        .tx_data_in        (tx_dat_reg),
        .tx_req            (tx_req_reg),
        .tx_rdy            (tx_rdy),
        .tx_active         (tx_active)
    );
    // Continuous assignments for outputs
    assign txd_pin      = txd_net;
    assign fifo_rx_data = rxd_net;
    assign fifo_rx_push = rx_push_net;
    assign fifo_tx_pop  = tx_pop_reg;

endmodule

`default_nettype wire
