`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: Souradeep 
// 
// Create Date: 30.03.2026 19:40:12
// Design Name: 
// Module Name: axi4_lite_peripheral_top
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
`include "axi4_lite_addr_map.vh"
`include "axi_uart.vh"
`include "axi_uart_defines.vh"
`include "chacha20_axi_map.vh"


module axi4_lite_peripheral_top #(
    parameter ADDR_WIDTH = `ADDR_WIDTH,
    parameter DATA_WIDTH = `DATA_WIDTH,
    parameter SLAVE_NUM  = `SLAVE_NUM,
    parameter [SLAVE_NUM*ADDR_WIDTH-1:0] SLAVE_BASE_ADDR = `SLAVE_BASE_ADDR_MAP,
    parameter [SLAVE_NUM*ADDR_WIDTH-1:0] SLAVE_ADDR_MASK = `SLAVE_ADDR_MASK_MAP
)(
    input  clk,
    input  rst,

    // Write interface
    input  write_start,
    input  [ADDR_WIDTH-1:0] write_addr,
    input  [DATA_WIDTH-1:0] write_data,
    input  [3:0] write_strobe,
    (* keep = "true", mark_debug = "true" *) output write_busy,

    // Read interface
    input  read_start,
    input  [ADDR_WIDTH-1:0] read_addr,
    (* keep = "true", mark_debug = "true" *) output [DATA_WIDTH-1:0] read_data,
    (* keep = "true", mark_debug = "true" *) output read_busy,
    
    // GPIO PERIPHERAL
    input  [31:0] gpio_input,
    (* keep = "true", mark_debug = "true" *) output [31:0] gpio_output,
    (* keep = "true", mark_debug = "true" *) output [31:0] gpio_oe,
    (* keep = "true", mark_debug = "true" *) output gpio_irq,
      
    //UART PERIPHERAL
    input  uart_rxd,
    (* keep = "true", mark_debug = "true" *) output uart_txd,
    (* keep = "true", mark_debug = "true" *) output uart_irq,
    
    //TIMER PERIPHERAL
    (* keep = "true", mark_debug = "true" *) output timer_irq,
    
    //Chacha 20 ACCELERATOR PERIPHERAL
    (* keep = "true", mark_debug = "true" *) output chacha_irq
);

    /////////////////////////////////////////////////////
    // Master interface signals
    /////////////////////////////////////////////////////
    
    wire [ADDR_WIDTH-1:0] master_awaddr;
    wire master_awvalid;
    wire master_awready;
    
    wire [DATA_WIDTH-1:0] master_wdata;
    wire [3:0] master_wstrb;
    wire master_wvalid;
    wire master_wready;
    
    wire [1:0] master_bresp;
    wire master_bvalid;
    wire master_bready;
    
    wire [ADDR_WIDTH-1:0] master_araddr;
    wire master_arvalid;
    wire master_arready;
    
    wire [DATA_WIDTH-1:0] master_rdata;
    wire [1:0] master_rresp;
    wire master_rvalid;
    wire master_rready;
    
    /////////////////////////////////////////////////////
    // Interconnect <-> Slave signals
    /////////////////////////////////////////////////////
    
    wire [SLAVE_NUM*ADDR_WIDTH-1:0] slave_AWADDR;
    wire [SLAVE_NUM-1:0] slave_AWVALID;
    wire [SLAVE_NUM-1:0] slave_AWREADY;
    
    wire [SLAVE_NUM*DATA_WIDTH-1:0] slave_WDATA;
    wire [SLAVE_NUM*4-1:0] slave_WSTRB;
    wire [SLAVE_NUM-1:0] slave_WVALID;
    wire [SLAVE_NUM-1:0] slave_WREADY;
    
    wire [SLAVE_NUM*2-1:0] slave_BRESP;
    wire [SLAVE_NUM-1:0] slave_BVALID;
    wire [SLAVE_NUM-1:0] slave_BREADY;
    
    wire [SLAVE_NUM*ADDR_WIDTH-1:0] slave_ARADDR;
    wire [SLAVE_NUM-1:0] slave_ARVALID;
    wire [SLAVE_NUM-1:0] slave_ARREADY;
    
    wire [SLAVE_NUM*DATA_WIDTH-1:0] slave_RDATA;
    wire [SLAVE_NUM*2-1:0] slave_RRESP;
    wire [SLAVE_NUM-1:0] slave_RVALID;
    wire [SLAVE_NUM-1:0] slave_RREADY;
    
    
    /////////////////////////////////////////////////////
    // Master
    /////////////////////////////////////////////////////
    
    axi4_lite_master_interface #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) master_inst (
    
        .clk(clk),
        .rst(rst),
    
        .write_start(write_start),
        .write_addr(write_addr),
        .write_data(write_data),
        .write_strobe(write_strobe),
        .write_busy(write_busy),
    
        .read_start(read_start),
        .read_addr(read_addr),
        .read_data(read_data),
        .read_busy(read_busy),
    
        .M_AXI_AWADDR(master_awaddr),
        .M_AXI_AWVALID(master_awvalid),
        .M_AXI_AWREADY(master_awready),
    
        .M_AXI_WDATA(master_wdata),
        .M_AXI_WSTRB(master_wstrb),
        .M_AXI_WVALID(master_wvalid),
        .M_AXI_WREADY(master_wready),
    
        .M_AXI_BRESP(master_bresp),
        .M_AXI_BVALID(master_bvalid),
        .M_AXI_BREADY(master_bready),
    
        .M_AXI_ARADDR(master_araddr),
        .M_AXI_ARVALID(master_arvalid),
        .M_AXI_ARREADY(master_arready),
    
        .M_AXI_RDATA(master_rdata),
        .M_AXI_RRESP(master_rresp),
        .M_AXI_RVALID(master_rvalid),
        .M_AXI_RREADY(master_rready)
    );
    
    /////////////////////////////////////////////////////
    // Interconnect
    /////////////////////////////////////////////////////

       axi4_lite_interconnect #(
        .ADDR_WIDTH (ADDR_WIDTH),
        .DATA_WIDTH (DATA_WIDTH),
        .SLAVE_NUM  (SLAVE_NUM),
        .SLAVE_BASE_ADDR(SLAVE_BASE_ADDR),
        .SLAVE_ADDR_MASK(SLAVE_ADDR_MASK)
    ) u_axi4_lite_interconnect (
    
        .clk (clk),
        .rst (rst),
    
        /////////////////////////////////////////////////////
        // MASTER -> INTERCONNECT
        /////////////////////////////////////////////////////
    
        .M_AXI_ARADDR  (master_araddr),
        .M_AXI_ARVALID (master_arvalid),
        .M_AXI_RREADY  (master_rready),
    
        .M_AXI_AWADDR  (master_awaddr),
        .M_AXI_AWVALID (master_awvalid),
    
        .M_AXI_WDATA   (master_wdata),
        .M_AXI_WVALID  (master_wvalid),
        .M_AXI_WSTRB   (master_wstrb),
    
        .M_AXI_BREADY  (master_bready),
    
        /////////////////////////////////////////////////////
        // INTERCONNECT -> SLAVES
        /////////////////////////////////////////////////////
    
        .S_AXI_AWADDR  (slave_AWADDR),
        .S_AXI_AWVALID (slave_AWVALID),
    
        .S_AXI_WDATA   (slave_WDATA),
        .S_AXI_WSTRB   (slave_WSTRB),
        .S_AXI_WVALID  (slave_WVALID),
    
        .S_AXI_BREADY  (slave_BREADY),
    
        .S_AXI_ARADDR  (slave_ARADDR),
        .S_AXI_ARVALID (slave_ARVALID),
    
        .S_AXI_RREADY  (slave_RREADY),
    
        /////////////////////////////////////////////////////
        // SLAVES -> INTERCONNECT
        /////////////////////////////////////////////////////
    
        .S_AXI_AWREADY (slave_AWREADY),
        .S_AXI_WREADY  (slave_WREADY),
    
        .S_AXI_BRESP   (slave_BRESP),
        .S_AXI_BVALID  (slave_BVALID),
    
        .S_AXI_ARREADY (slave_ARREADY),
    
        .S_AXI_RDATA   (slave_RDATA),
        .S_AXI_RRESP   (slave_RRESP),
        .S_AXI_RVALID  (slave_RVALID),
    
        /////////////////////////////////////////////////////
        // INTERCONNECT -> MASTER
        /////////////////////////////////////////////////////
    
        .M_AXI_RDATA   (master_rdata),
        .M_AXI_RVALID  (master_rvalid),
    
        .M_AXI_ARREADY (master_arready),
        .M_AXI_AWREADY (master_awready),
        .M_AXI_WREADY  (master_wready),
    
        .M_AXI_BVALID  (master_bvalid),
        .M_AXI_BRESP   (master_bresp),
        .M_AXI_RRESP   (master_rresp)
    
    );
    
    /////////////////////////////////////////////////////
    // AXI SLAVE INTERFACES
    /////////////////////////////////////////////////////
    
    
    
    /////////////////////////////////////////////////////
    // SLAVE 0  -  DATA MEMORY 
    /////////////////////////////////////////////////////
    
    
    data_memory_axi u_mem (
        .clk(clk),
        .rst(rst),
    
        .axi_awaddr(slave_AWADDR[0*ADDR_WIDTH +: ADDR_WIDTH]),
        .axi_awvalid(slave_AWVALID[0]),
        .axi_awready(slave_AWREADY[0]),
    
        .axi_wdata(slave_WDATA[0*DATA_WIDTH +: DATA_WIDTH]),
        .axi_wstrb(slave_WSTRB[0*4 +: 4]),
        .axi_wvalid(slave_WVALID[0]),
        .axi_wready(slave_WREADY[0]),
    
        .axi_bresp(slave_BRESP[0*2 +: 2]),
        .axi_bvalid(slave_BVALID[0]),
        .axi_bready(slave_BREADY[0]),
    
        .axi_araddr(slave_ARADDR[0*ADDR_WIDTH +: ADDR_WIDTH]),
        .axi_arvalid(slave_ARVALID[0]),
        .axi_arready(slave_ARREADY[0]),
    
        .axi_rdata(slave_RDATA[0*DATA_WIDTH +: DATA_WIDTH]),
        .axi_rresp(slave_RRESP[0*2 +: 2]),
        .axi_rvalid(slave_RVALID[0]),
        .axi_rready(slave_RREADY[0])
    );
    
    /////////////////////////////////////////////////////
    // SLAVE 1  -  GPIO PERIPHERAL
    /////////////////////////////////////////////////////
    
    gpio_top_module u_gpio (
        .clk_i(clk),
        .rst_i(rst),
    
        .s_axi_awvalid_i (slave_AWVALID[1]),
        .s_axi_awaddr_i  (slave_AWADDR[1*ADDR_WIDTH +: ADDR_WIDTH]),
        .s_axi_awready_o (slave_AWREADY[1]),
    
        .s_axi_wvalid_i  (slave_WVALID[1]),
        .s_axi_wdata_i   (slave_WDATA[1*DATA_WIDTH +: DATA_WIDTH]),
        .s_axi_wstrb_i   (slave_WSTRB[1*4 +: 4]),
        .s_axi_wready_o  (slave_WREADY[1]),
    
        .s_axi_bready_i  (slave_BREADY[1]),
        .s_axi_bvalid_o  (slave_BVALID[1]),
        .s_axi_bresp_o   (slave_BRESP[1*2 +: 2]),
    
        .s_axi_arvalid_i (slave_ARVALID[1]),
        .s_axi_araddr_i  (slave_ARADDR[1*ADDR_WIDTH +: ADDR_WIDTH]),
        .s_axi_arready_o (slave_ARREADY[1]),
    
        .s_axi_rready_i  (slave_RREADY[1]),
        .s_axi_rvalid_o  (slave_RVALID[1]),
        .s_axi_rdata_o   (slave_RDATA[1*DATA_WIDTH +: DATA_WIDTH]),
        .s_axi_rresp_o   (slave_RRESP[1*2 +: 2]),
    
        .gpio_input_i(gpio_input),
        .gpio_output_o(gpio_output),
        .gpio_output_enable_o(gpio_oe),
        .intr_o(gpio_irq)
    );
    
    /////////////////////////////////////////////////////
    // SLAVE 2 -  UART PERIPHERAL
    /////////////////////////////////////////////////////

    axi_uart_lite_wrapper u_uart (
        .clk_sys(clk),        
        .axi_rst_n(~rst),
    

        .axi_araddr  (slave_ARADDR[2*ADDR_WIDTH +: ADDR_WIDTH]),
        .axi_arvalid (slave_ARVALID[2]),
        .axi_arready (slave_ARREADY[2]),
    

        .axi_rdata   (slave_RDATA[2*DATA_WIDTH +: DATA_WIDTH]),
        .axi_rresp   (slave_RRESP[2*2 +: 2]),
        .axi_rvalid  (slave_RVALID[2]),
        .axi_rready  (slave_RREADY[2]),
    

        .axi_awaddr  (slave_AWADDR[2*ADDR_WIDTH +: ADDR_WIDTH]),
        .axi_awvalid (slave_AWVALID[2]),
        .axi_awready (slave_AWREADY[2]),
    

        .axi_wdata   (slave_WDATA[2*DATA_WIDTH +: DATA_WIDTH]),
        .axi_wstrb   (slave_WSTRB[2*4 +: 4]),
        .axi_wvalid  (slave_WVALID[2]),
        .axi_wready  (slave_WREADY[2]),
    

        .axi_bresp   (slave_BRESP[2*2 +: 2]),
        .axi_bvalid  (slave_BVALID[2]),
        .axi_bready  (slave_BREADY[2]),
    

        .uart_rxd (uart_rxd),
        .uart_txd (uart_txd),
        .uart_irq  (uart_irq)
    );
    
  
    ///////////////////////////////////////////////////
    //  SLAVE 3 -  CHACHA20 CRYPTOGRAPHIC ACCELERATOR
    ///////////////////////////////////////////////////
    
    chacha20_axi_top u_chacha20 (

        .clk_sys (clk),
        .axi_rst (rst),
    

        .axi_araddr  (slave_ARADDR[3*ADDR_WIDTH +: ADDR_WIDTH]),
        .axi_arvalid (slave_ARVALID[3]),
        .axi_arready (slave_ARREADY[3]),
    

        .axi_rdata  (slave_RDATA[3*DATA_WIDTH +: DATA_WIDTH]),
        .axi_rresp  (slave_RRESP[3*2 +: 2]),
        .axi_rvalid (slave_RVALID[3]),
        .axi_rready (slave_RREADY[3]),
    

        .axi_awaddr  (slave_AWADDR[3*ADDR_WIDTH +: ADDR_WIDTH]),
        .axi_awvalid (slave_AWVALID[3]),
        .axi_awready (slave_AWREADY[3]),
    

        .axi_wdata  (slave_WDATA[3*DATA_WIDTH +: DATA_WIDTH]),
        .axi_wstrb  (slave_WSTRB[3*4 +: 4]),
        .axi_wvalid (slave_WVALID[3]),
        .axi_wready (slave_WREADY[3]),
    

        .axi_bresp  (slave_BRESP[3*2 +: 2]),
        .axi_bvalid (slave_BVALID[3]),
        .axi_bready (slave_BREADY[3]),
    
        .chacha_intr (chacha_irq)
    );
    
    ///////////////////////////////////////////////////
    //  SLAVE 4 -  TIMER PERIPHERAL
    ///////////////////////////////////////////////////
    
    system_timer u_system_timer (

        .clk_i (clk),
        .rst_i (rst),
    

        .cfg_awvalid_i (slave_AWVALID[4]),
        .cfg_awaddr_i  (slave_AWADDR[4*ADDR_WIDTH +: ADDR_WIDTH]),
        .cfg_awready_o (slave_AWREADY[4]),
    

        .cfg_wvalid_i (slave_WVALID[4]),
        .cfg_wdata_i  (slave_WDATA[4*DATA_WIDTH +: DATA_WIDTH]),
        .cfg_wstrb_i  (slave_WSTRB[4*4 +: 4]),
        .cfg_wready_o (slave_WREADY[4]),
    

        .cfg_bvalid_o (slave_BVALID[4]),
        .cfg_bresp_o  (slave_BRESP[4*2 +: 2]),
        .cfg_bready_i (slave_BREADY[4]),
    

        .cfg_arvalid_i (slave_ARVALID[4]),
        .cfg_araddr_i  (slave_ARADDR[4*ADDR_WIDTH +: ADDR_WIDTH]),
        .cfg_arready_o (slave_ARREADY[4]),
    

        .cfg_rvalid_o (slave_RVALID[4]),
        .cfg_rdata_o  (slave_RDATA[4*DATA_WIDTH +: DATA_WIDTH]),
        .cfg_rresp_o  (slave_RRESP[4*2 +: 2]),
        .cfg_rready_i (slave_RREADY[4]),
    

        .timer_irq (timer_irq)
    );
    
endmodule

