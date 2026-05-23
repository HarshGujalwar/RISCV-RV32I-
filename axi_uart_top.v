`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 30.03.2026 20:20:23
// Design Name: 
// Module Name: axi_uart_top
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
 * Module: axi4_lite_uart_core
 * Description: Top-level AXI4-Lite slave interface for the UART core. 
 * Bridges AXI read/write channels to the internal UART controller and FIFOs.
 */
module axi_uart_top (
    // AXI Clock and Reset
    input  wire         clk_sys,
    //input  wire         axi_clk,
    input  wire         axi_rst_n,

    // AXI Read Address Channel
    input  wire [3:0]   axi_arid,
    input  wire [11:0]  axi_araddr,
    input  wire         axi_arvalid,
    output wire         axi_arready,

    // AXI Read Data Channel
    output wire [3:0]   axi_rid,
    output wire [31:0]  axi_rdata,
    output wire [1:0]   axi_rresp,
    output wire         axi_rvalid,
    input  wire         axi_rready,

    // AXI Write Address Channel
    input  wire [3:0]   axi_awid,
    input  wire [11:0]  axi_awaddr,
    input  wire         axi_awvalid,
    output wire         axi_awready,

    // AXI Write Data Channel
    input  wire [31:0]  axi_wdata,
    input  wire [3:0]   axi_wstrb,
    input  wire         axi_wvalid,
    output wire         axi_wready,

    // AXI Write Response Channel
    output wire [3:0]   axi_bid,
    output wire [1:0]   axi_bresp,
    output wire         axi_bvalid,
    input  wire         axi_bready,

    // UART External Interfaces
    input  wire         uart_rxd,
    output wire         uart_txd,
    output reg          uart_irq
);

    // Includes
    `include "axi_uart_defines.vh"
    `include "axi_uart.vh"

    // Configuration Constants
    localparam DATA_W   = `_AXI_UART_DATA_WIDTH_;
    localparam ADDR_W   = `_AXI_UART_ADDR_WIDTH_;
    localparam DIV_W    = `_AXI_UART_DIV_WIDTH_;
    localparam ID_W     = `_AXI_UART_ID_WIDTH_;
    localparam RESP_W   = `_AXI_UART_RESP_WIDTH_;
    localparam FIFO_D   = `_AXI_UART_FIFO_DEPTH_;
    localparam FIFO_A   = $clog2(FIFO_D);
    localparam UART_W   = `_DATA_WIDTH_UART_;
    localparam INIT_DIV = `_UART_BAUDRATE_DIV_INIT_;
    
    localparam ADDR_LSB = $clog2(DATA_W / 8);

    // Memory Map Definitions
    localparam REG_RBR       = `_UART_RBR_;
    localparam REG_THR       = `_UART_THR_;
    localparam REG_IER       = `_UART_IER_;
    localparam REG_DIV       = `_UART_BAUD_DIVISOR_;
    localparam REG_LCR       = `_UART_LCR_;
    localparam REG_LSR       = `_UART_LSR_;

    // Config Bits
    localparam BIT_DLAB      = `_UART_CONFIG_DLAB_;
    localparam BIT_STOP      = `_UART_CONFIG_STOP_BITS_;
    localparam BIT_PAR_EN    = `_UART_CONFIG_PARITY_EN_;
    localparam BIT_PAR_MOD   = `_UART_CONFIG_PARITY_MODE_;

    // Internal synchronizer signals
    wire write_req = axi_awvalid & axi_wvalid;
    wire write_done = ~(axi_awvalid | axi_wvalid | axi_bvalid);
    wire read_req  = axi_arvalid;
    wire read_done = ~(axi_arvalid | axi_rvalid);

    reg sync_wr, sync_wr_nxt;
    reg sync_rd, sync_rd_nxt;

    // Base AXI Registers
    reg awready_reg, awready_nxt;
    reg wready_reg,  wready_nxt;
    reg bvalid_reg,  bvalid_nxt;
    reg [1:0] bresp_reg, bresp_nxt;
    reg [3:0] bid_reg,   bid_nxt;

    reg arready_reg, arready_nxt;
    reg rvalid_reg,  rvalid_nxt;
    reg [1:0] rresp_reg, rresp_nxt;
    reg [3:0] rid_reg,   rid_nxt;
    reg [31:0] rdata_reg, rdata_nxt;

    // FIFO & Controller connections
    // REPLACE THIS:
    // wire [FIFO_A:0]   rx_sts, tx_sts;

    // WITH THIS:
    wire [FIFO_A:0]   rx_sts;
    wire [FIFO_A+3:0] tx_sts;
    wire [UART_W-1:0] rx_fifo_out, tx_fifo_in, uart_rx_data, uart_tx_data;
    
    reg clr_rx, clr_rx_nxt;
    reg pull_rx, pull_rx_nxt;
    wire push_rx;
    
    reg clr_tx, clr_tx_nxt;
    reg push_tx, push_tx_nxt;
    reg [UART_W-1:0] tx_data_reg, tx_data_nxt;
    wire pull_tx, load_tx;

    // Config registers
    reg [DATA_W-1:0] lcr_reg, lcr_nxt;
    reg [DIV_W-1:0]  baud_reg, baud_nxt;
    reg [DIV_W-1:0]  div_cache, div_cache_nxt;
    reg              irq_en, irq_en_nxt;

    // UART Config Parsing
    wire cfg_dlab    = lcr_reg[BIT_DLAB];
    wire cfg_stop    = lcr_reg[BIT_STOP];
    wire cfg_par_en  = lcr_reg[BIT_PAR_EN];
    wire cfg_par_mod = lcr_reg[BIT_PAR_MOD];

    // Status mapping
    wire rx_has_data = ~rx_sts[FIFO_A];
    (* keep = "true" *)wire tx_is_full  = tx_sts[FIFO_A+2];
    wire tx_has_spc  = tx_sts[FIFO_A+1];

    // Direct assignment replacing the generate loop for LSR
    wire [31:0] lsr_reg = {
        25'd0, 
        tx_has_spc,             // BIT 6: TEMT
        tx_has_spc,             // BIT 5: THRE
        4'd0, 
        rx_has_data  // BIT 0: DATA_READY
    };

    // AXI Sync Logic
    always @(*) begin
        sync_wr_nxt = sync_wr;
        if (!sync_wr) sync_wr_nxt = (write_done & awready_reg & wready_reg) ? 1'b1 : 1'b0;
        else          sync_wr_nxt = (~(awready_reg | wready_reg | bvalid_reg)) ? 1'b0 : 1'b1;

        sync_rd_nxt = 1'b0;
        if (!sync_rd) sync_rd_nxt = (read_done & arready_reg) ? 1'b1 : 1'b0;
        else          sync_rd_nxt = (~(arready_reg | rvalid_reg)) ? 1'b0 : 1'b1;
    end

    // FIX (Bug 1): sync_wr/sync_rd are now clocked on clk_sys, the same domain
    // as the FSM state registers. The previous code clocked these on axi_clk,
    // creating a CDC path: axi_clk-domain FFs drove combinational logic that
    // also read clk_sys-domain FFs (awready_reg, bvalid_reg, etc.), and their
    // outputs fanned into clk_sys output assigns (axi_awready = ... & ~sync_wr).
    // Post-synthesis, the tool saw async paths between the two clock domains and
    // reported setup/hold violations. Moving to a single clock resolves this.
    // NOTE: axi_clk is kept as a port for interface compatibility; connect it to
    // the same source as clk_sys in the integrating wrapper or XDC constraint.

//    // AXI Output Assignments
//    assign axi_awready = (write_req & ~sync_wr) ? awready_reg : 1'b0;
//    assign axi_wready  = (write_req & ~sync_wr) ? wready_reg  : 1'b0;
//    assign axi_bid     = bid_reg;
//    assign axi_bresp   = (write_req & ~sync_wr) ? bresp_reg   : 2'b00;
//    assign axi_bvalid  = (write_req & ~sync_wr) ? bvalid_reg  : 1'b0;
    
//    assign axi_arready = (read_req & ~sync_rd)  ? arready_reg : 1'b0;
//    assign axi_rid     = rid_reg;
//    assign axi_rdata   = rdata_reg;
//    assign axi_rresp   = (read_req & ~sync_rd)  ? rresp_reg   : 2'b00;
//    assign axi_rvalid  = (read_req & ~sync_rd)  ? rvalid_reg  : 1'b0;

// AXI Output Assignments (FIXED)
    assign axi_awready = awready_reg;
    assign axi_wready  = wready_reg;
    assign axi_bid     = bid_reg;
    assign axi_bresp   = bresp_reg;
    assign axi_bvalid  = bvalid_reg;
    
    assign axi_arready = arready_reg;
    assign axi_rid     = rid_reg;
    assign axi_rdata   = rdata_reg;
    assign axi_rresp   = rresp_reg;
    assign axi_rvalid  = rvalid_reg;

    // -------------------------------------------------------------------------
    // READ CHANNEL FSM
    // -------------------------------------------------------------------------
    localparam ST_RD_RST  = 2'd0;
    localparam ST_RD_CFG  = 2'd1;
    localparam ST_RD_IDLE = 2'd2;
    localparam ST_RD_ACK  = 2'd3;
    reg [1:0] rd_st, rd_st_nxt;

    always @(*) begin
        arready_nxt = arready_reg;
        rdata_nxt   = rdata_reg;
        rresp_nxt   = rresp_reg;
        rvalid_nxt  = rvalid_reg;
        rid_nxt     = rid_reg;
        clr_rx_nxt  = clr_rx;
        pull_rx_nxt = pull_rx;
        rd_st_nxt   = rd_st;

        case (rd_st)
            ST_RD_RST: begin
                arready_nxt = 1'b0; rdata_nxt = 0; rresp_nxt = 0; rvalid_nxt = 0;
                rid_nxt = 0; clr_rx_nxt = 1'b1; pull_rx_nxt = 1'b0;
                rd_st_nxt = ST_RD_CFG;
            end
            ST_RD_CFG: begin
                arready_nxt = 1'b0; rresp_nxt = 0; rvalid_nxt = 0;
                rid_nxt = 0; clr_rx_nxt = 1'b1;
                rd_st_nxt = ST_RD_IDLE;
            end
            // Inside the READ CHANNEL FSM:
            ST_RD_IDLE: begin
                clr_rx_nxt = 1'b0; // FIX: Release RX FIFO reset immediately!
                if (read_req) begin
                // ... rest of the code
                    rid_nxt = axi_arid;
                    arready_nxt = 1'b1;
                    rresp_nxt   = 2'b00;
                    rvalid_nxt  = 1'b1;
                    
                    if (axi_araddr[ADDR_W-1:ADDR_LSB] == REG_RBR) begin
                        if (cfg_dlab == 0) begin
                            rdata_nxt = {{(DATA_W-UART_W){1'b0}}, rx_fifo_out};
                            pull_rx_nxt = 1'b1;
                        end else begin
                            rdata_nxt = rdata_reg; // Retain
                        end
                        rd_st_nxt = ST_RD_ACK;
                    end 
                    else if (axi_araddr[ADDR_W-1:ADDR_LSB] == REG_LSR) begin
                        rdata_nxt = lsr_reg;
                        rd_st_nxt = ST_RD_ACK;
                    end 
                    else begin
                        arready_nxt = 1'b0;
                        rvalid_nxt  = 1'b0;
                        rd_st_nxt   = ST_RD_ACK;
                    end
                end else begin
                    arready_nxt = 1'b0; rresp_nxt = 0; rvalid_nxt = 0;
                    rd_st_nxt = ST_RD_IDLE;
                end
            end
            // Inside the READ CHANNEL FSM:
            ST_RD_ACK: begin
                arready_nxt = 1'b0;
                pull_rx_nxt = 1'b0;
                
                // FIX: Wait for master to accept the read data
                if (axi_rready) begin
                    rvalid_nxt = 1'b0;
                    rid_nxt = 0;
                    rd_st_nxt = ST_RD_IDLE;
                end else begin
                    rvalid_nxt = 1'b1; // Hold valid high
                    rd_st_nxt = ST_RD_ACK;
                end
            end
        endcase
    end

    // -------------------------------------------------------------------------
    // WRITE CHANNEL FSM
    // -------------------------------------------------------------------------
    localparam ST_WR_RST  = 2'd0;
    localparam ST_WR_IDLE = 2'd1;
    localparam ST_WR_ACK  = 2'd2;
    reg [1:0] wr_st, wr_st_nxt;

    always @(*) begin
        awready_nxt   = awready_reg;
        wready_nxt    = wready_reg;
        bvalid_nxt    = bvalid_reg;
        bresp_nxt     = bresp_reg;
        bid_nxt       = bid_reg;
        clr_tx_nxt    = clr_tx;
        push_tx_nxt   = push_tx;
        tx_data_nxt   = tx_data_reg;
        baud_nxt      = baud_reg;
        div_cache_nxt = div_cache;
        lcr_nxt       = lcr_reg;
        irq_en_nxt    = irq_en;
        wr_st_nxt     = wr_st;

        case (wr_st)
            ST_WR_RST: begin
                awready_nxt = 0; wready_nxt = 0; bvalid_nxt = 0; bresp_nxt = 0; bid_nxt = 0;
                clr_tx_nxt = 1'b1; push_tx_nxt = 0; tx_data_nxt = 0;
                baud_nxt = INIT_DIV[DIV_W-1:0]; div_cache_nxt = INIT_DIV[DIV_W-1:0];
                lcr_nxt = 0; irq_en_nxt = 0;
                wr_st_nxt = ST_WR_IDLE;
            end
            // Inside the WRITE CHANNEL FSM:
            ST_WR_IDLE: begin
                clr_tx_nxt = 1'b0; // FIX: Release TX FIFO reset immediately!
                if (write_req) begin
                // ... rest of the code
                    bid_nxt = axi_awid;
                    
                    if (axi_awaddr[ADDR_W-1:ADDR_LSB] == REG_THR) begin
                        if (cfg_dlab == 0) begin
                            if (!tx_is_full) begin
                                awready_nxt = 1'b1;
                                wready_nxt = 1'b1; bvalid_nxt = 1'b1; bresp_nxt = 2'b00;
                                push_tx_nxt = 1'b1; tx_data_nxt = axi_wdata[UART_W-1:0];
                                wr_st_nxt = ST_WR_ACK;
                                
                                // NEW: Tell the terminal we accepted data
                                $display("  >>> [UART CORE RTL]: AXI Master gave me '%c'. TX FIFO has space. Accepting!", axi_wdata[7:0]);
                                
                            end else begin
                                // NEW: Tell the terminal we are stalling the bus
                                $display("  !!! [UART CORE RTL]: TX BUSY! FIFO is FULL (4 bytes max). Raising backpressure to block AXI Master!");
                                
                                // Notice we DO NOT assert awready_nxt or wready_nxt here.
                                // This is the actual hardware stall.
                            end
                        end else begin
                            awready_nxt = 1'b1;
                            wready_nxt = 1'b1; bvalid_nxt = 1'b1; bresp_nxt = 2'b00;
                            wr_st_nxt = ST_WR_ACK;
                        end
                    end 
                    else if (axi_awaddr[ADDR_W-1:ADDR_LSB] == REG_IER) begin
                        awready_nxt = 1'b1; wready_nxt = 1'b1; bvalid_nxt = 1'b1; bresp_nxt = 2'b00;
                        if (cfg_dlab == 0) irq_en_nxt = axi_wdata[0];
                        wr_st_nxt = ST_WR_ACK;
                    end 
                    else if (axi_awaddr[ADDR_W-1:ADDR_LSB] == REG_DIV) begin
                        awready_nxt = 1'b1; wready_nxt = 1'b1; bvalid_nxt = 1'b1; bresp_nxt = 2'b00;
                        if (cfg_dlab == 1) div_cache_nxt = axi_wdata[DIV_W-1:0];
                        wr_st_nxt = ST_WR_ACK;
                    end 
                    else if (axi_awaddr[ADDR_W-1:ADDR_LSB] == REG_LCR) begin
                        awready_nxt = 1'b1; wready_nxt = 1'b1; bvalid_nxt = 1'b1; bresp_nxt = 2'b00;
                        lcr_nxt = axi_wdata;
                        wr_st_nxt = ST_WR_ACK;
                    end 
                    else begin
                        // Catch-all to prevent AXI bus hanging
                        awready_nxt = 1'b1; wready_nxt = 1'b1; bvalid_nxt = 1'b1; bresp_nxt = 2'b00;
                        wr_st_nxt = ST_WR_ACK;
                    end
                end else begin
                    awready_nxt = 0; wready_nxt = 0; bvalid_nxt = 0; bresp_nxt = 0;
                    wr_st_nxt = ST_WR_IDLE;
                end
            end
            // Inside the WRITE CHANNEL FSM:
            ST_WR_ACK: begin
                awready_nxt = 0;
                wready_nxt = 0;
                push_tx_nxt = 0;
                
                // FIX: Wait for master to accept the write response
                if (axi_bready) begin
                    bvalid_nxt = 1'b0;
                    bid_nxt = 0;
                    baud_nxt = div_cache_nxt;
                    wr_st_nxt = ST_WR_IDLE;
                end else begin
                    bvalid_nxt = 1'b1; // Hold valid high
                    wr_st_nxt = ST_WR_ACK;
                end
            end
            default: wr_st_nxt = ST_WR_RST;
        endcase
    end

    // Clocked updates for both FSMs
    always @(posedge clk_sys or negedge axi_rst_n) begin
        if (!axi_rst_n) begin
            // FIX (Bug 1 continued): sync_wr/sync_rd now reset and update here,
            // in the same clk_sys domain as all other FSM registers.
            sync_wr <= 1'b0;
            sync_rd <= 1'b0;
            rd_st <= ST_RD_RST;
            wr_st <= ST_WR_RST;
            arready_reg <= 0; rdata_reg <= 0; rresp_reg <= 0; rvalid_reg <= 0; rid_reg <= 0;
            clr_rx <= 1; pull_rx <= 0;
            awready_reg <= 0; wready_reg <= 0; bvalid_reg <= 0; bresp_reg <= 0; bid_reg <= 0;
            clr_tx <= 1; push_tx <= 0; tx_data_reg <= 0;
            baud_reg <= INIT_DIV[DIV_W-1:0]; div_cache <= INIT_DIV[DIV_W-1:0];
            lcr_reg <= 0; irq_en <= 0;
            uart_irq <= 0;
        end else begin
            sync_wr <= sync_wr_nxt;
            sync_rd <= sync_rd_nxt;
            rd_st <= rd_st_nxt;
            wr_st <= wr_st_nxt;
            arready_reg <= arready_nxt; rdata_reg <= rdata_nxt; rresp_reg <= rresp_nxt; rvalid_reg <= rvalid_nxt; rid_reg <= rid_nxt;
            clr_rx <= clr_rx_nxt; pull_rx <= pull_rx_nxt;
            awready_reg <= awready_nxt; wready_reg <= wready_nxt; bvalid_reg <= bvalid_nxt; bresp_reg <= bresp_nxt; bid_reg <= bid_nxt;
            clr_tx <= clr_tx_nxt; push_tx <= push_tx_nxt; tx_data_reg <= tx_data_nxt;
            baud_reg <= baud_nxt; div_cache <= div_cache_nxt;
            lcr_reg <= lcr_nxt; irq_en <= irq_en_nxt;
            
            // Interrupt generation
            uart_irq <= (rx_has_data & irq_en);
        end
    end

    // -------------------------------------------------------------------------
    // UART Controller & FIFOs 
    // -------------------------------------------------------------------------
    
    uart_controller #(
        .FRAME_W(UART_W),
        .REG_W(DATA_W),
        .BAUD_W(DIV_W)
    ) core_inst (
        .sys_clk       (clk_sys),
        .sys_rst_n     (axi_rst_n),
        .cfg_en        (1'b1),
        .cfg_stop_bit  (cfg_stop),
        .cfg_par_en    (cfg_par_en),
        .cfg_par_mod   (cfg_par_mod),
        .cfg_baud_div  (baud_reg),
        .rxd_pin       (uart_rxd),
        .txd_pin       (uart_txd),
        .fifo_rx_data  (uart_rx_data),
        .fifo_rx_push  (push_rx),
        .fifo_tx_valid (load_tx),
        .fifo_tx_data  (uart_tx_data),
        .fifo_tx_pop   (pull_tx)
    );

    axi_internal_fifo #(
        .MEM_DEPTH(FIFO_D),
        .WORD_WIDTH(UART_W),
        .PTR_WIDTH(FIFO_A),
        .CFG_FLAGS(3'b000) 
    ) rx_buffer (
        .clk(clk_sys),
        .rst_n(axi_rst_n),
        .sw_rst(clr_rx),
        .wr_en(push_rx),
        .rd_en(pull_rx),
        .din(uart_rx_data),
        .dout(rx_fifo_out),
        .status_flags(rx_sts)
    );

    axi_internal_fifo #(
        .MEM_DEPTH(FIFO_D),
        .WORD_WIDTH(UART_W),
        .PTR_WIDTH(FIFO_A),
        .CFG_FLAGS(3'b111) 
    ) tx_buffer (
        .clk(clk_sys),
        .rst_n(axi_rst_n),
        .sw_rst(clr_tx),
        .wr_en(push_tx),
        .rd_en(pull_tx),
        .din(tx_data_reg),
        .dout(uart_tx_data),
        .status_flags(tx_sts)
    );

    assign load_tx = tx_sts[FIFO_A+3];

endmodule
`default_nettype wire
