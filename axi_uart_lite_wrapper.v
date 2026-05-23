`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 30.03.2026 20:12:42
// Design Name: 
// Module Name: axi_uart_lite_wrapper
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

module axi_uart_lite_wrapper (
    // =========================================================
    // Clock and Reset
    // =========================================================
    input  wire        clk_sys,
    //input  wire        axi_clk,
    input  wire        axi_rst_n,

    // =========================================================
    // STANDARD AXI4-LITE INTERFACE 
    // =========================================================
    // Read Address Channel
    input  wire [31:0] axi_araddr,
    input  wire        axi_arvalid,
    output wire        axi_arready,

    // Read Data Channel
    output wire [31:0] axi_rdata,
    output wire [1:0]  axi_rresp,
    output wire        axi_rvalid,
    input  wire        axi_rready,

    // Write Address Channel
    input  wire [31:0] axi_awaddr,
    input  wire        axi_awvalid,
    output wire        axi_awready,

    // Write Data Channel
    input  wire [31:0] axi_wdata,
    input  wire [3:0]  axi_wstrb,
    input  wire        axi_wvalid,
    output wire        axi_wready,

    // Write Response Channel
    output wire [1:0]  axi_bresp,
    output wire        axi_bvalid,
    input  wire        axi_bready,

    // =========================================================
    // UART External Interfaces
    // =========================================================
    input  wire        uart_rxd,
    output wire        uart_txd,
    output wire        uart_irq
);

    // =========================================================
    // DUMMY WIRES FOR UNUSED OUTPUTS
    // This gives the core's unused outputs a physical wire to 
    // drive, preventing "unconnected port" warnings in Vivado.
    // =========================================================
    wire [3:0] unused_rid;
    wire [3:0] unused_bid;

    // =========================================================
    // INSTANTIATE THE ORIGINAL CORE
    // =========================================================
    axi_uart_top u_axi_uart_core (
        .clk_sys      (clk_sys),
       // .axi_clk      (axi_clk),
        .axi_rst_n    (axi_rst_n),

        // --- READ ADDRESS CHANNEL ---
        .axi_arid     (4'b0000),       // Safely hardwired to 0
        .axi_araddr   (axi_araddr[11:0]),
        .axi_arvalid  (axi_arvalid),
        .axi_arready  (axi_arready),

        // --- READ DATA CHANNEL ---
        .axi_rid      (unused_rid),    // Caught by dummy wire
        .axi_rdata    (axi_rdata),
        .axi_rresp    (axi_rresp),
        .axi_rvalid   (axi_rvalid),
        .axi_rready   (axi_rready),

        // --- WRITE ADDRESS CHANNEL ---
        .axi_awid     (4'b0000),       // Safely hardwired to 0
        .axi_awaddr   (axi_awaddr[11:0]),
        .axi_awvalid  (axi_awvalid),
        .axi_awready  (axi_awready),

        // --- WRITE DATA CHANNEL ---
        .axi_wdata    (axi_wdata),
        .axi_wstrb    (axi_wstrb),
        .axi_wvalid   (axi_wvalid),
        .axi_wready   (axi_wready),

        // --- WRITE RESPONSE CHANNEL ---
        .axi_bid      (unused_bid),    // Caught by dummy wire
        .axi_bresp    (axi_bresp),
        .axi_bvalid   (axi_bvalid),
        .axi_bready   (axi_bready),

        // --- PHYSICAL UART ---
        .uart_rxd     (uart_rxd),
        .uart_txd     (uart_txd),
        .uart_irq     (uart_irq)
    );

endmodule
`default_nettype wire
