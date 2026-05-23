`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 30.03.2026 23:24:01
// Design Name: 
// Module Name: gpio_top_module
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

//////////////////////////////////////////////////////////////////////////////////
// Module Name: gpio_top_module
// Description: AXI-Lite GPIO Peripheral with safe CDC, AXI handshaking, 
//              and WSTRB support.
//////////////////////////////////////////////////////////////////////////////////

`define GPIO_DIRECTION    8'h0
    `define GPIO_DIRECTION_OUTPUT_DEFAULT    0
    `define GPIO_DIRECTION_OUTPUT_B          0
    `define GPIO_DIRECTION_OUTPUT_T          31
    `define GPIO_DIRECTION_OUTPUT_W          32
    `define GPIO_DIRECTION_OUTPUT_R          31:0

`define GPIO_INPUT    8'h4
    `define GPIO_INPUT_VALUE_DEFAULT    0
    `define GPIO_INPUT_VALUE_B          0
    `define GPIO_INPUT_VALUE_T          31
    `define GPIO_INPUT_VALUE_W          32
    `define GPIO_INPUT_VALUE_R          31:0

`define GPIO_OUTPUT    8'h8
    `define GPIO_OUTPUT_DATA_DEFAULT    0
    `define GPIO_OUTPUT_DATA_B          0
    `define GPIO_OUTPUT_DATA_T          31
    `define GPIO_OUTPUT_DATA_W          32
    `define GPIO_OUTPUT_DATA_R          31:0

`define GPIO_OUTPUT_SET    8'hc
    `define GPIO_OUTPUT_SET_DATA_DEFAULT    0
    `define GPIO_OUTPUT_SET_DATA_B          0
    `define GPIO_OUTPUT_SET_DATA_T          31
    `define GPIO_OUTPUT_SET_DATA_W          32
    `define GPIO_OUTPUT_SET_DATA_R          31:0

`define GPIO_OUTPUT_CLR    8'h10
    `define GPIO_OUTPUT_CLR_DATA_DEFAULT    0
    `define GPIO_OUTPUT_CLR_DATA_B          0
    `define GPIO_OUTPUT_CLR_DATA_T          31
    `define GPIO_OUTPUT_CLR_DATA_W          32
    `define GPIO_OUTPUT_CLR_DATA_R          31:0

`define GPIO_INT_MASK    8'h14
    `define GPIO_INT_MASK_ENABLE_DEFAULT    0
    `define GPIO_INT_MASK_ENABLE_B          0
    `define GPIO_INT_MASK_ENABLE_T          31
    `define GPIO_INT_MASK_ENABLE_W          32
    `define GPIO_INT_MASK_ENABLE_R          31:0

`define GPIO_INT_SET    8'h18
    `define GPIO_INT_SET_SW_IRQ_DEFAULT    0
    `define GPIO_INT_SET_SW_IRQ_B          0
    `define GPIO_INT_SET_SW_IRQ_T          31
    `define GPIO_INT_SET_SW_IRQ_W          32
    `define GPIO_INT_SET_SW_IRQ_R          31:0

`define GPIO_INT_CLR    8'h1c
    `define GPIO_INT_CLR_ACK_DEFAULT    0
    `define GPIO_INT_CLR_ACK_B          0
    `define GPIO_INT_CLR_ACK_T          31
    `define GPIO_INT_CLR_ACK_W          32
    `define GPIO_INT_CLR_ACK_R          31:0

`define GPIO_INT_STATUS    8'h20
    `define GPIO_INT_STATUS_RAW_DEFAULT    0
    `define GPIO_INT_STATUS_RAW_B          0
    `define GPIO_INT_STATUS_RAW_T          31
    `define GPIO_INT_STATUS_RAW_W          32
    `define GPIO_INT_STATUS_RAW_R          31:0

`define GPIO_INT_LEVEL    8'h24
    `define GPIO_INT_LEVEL_ACTIVE_HIGH_DEFAULT    0
    `define GPIO_INT_LEVEL_ACTIVE_HIGH_B          0
    `define GPIO_INT_LEVEL_ACTIVE_HIGH_T          31
    `define GPIO_INT_LEVEL_ACTIVE_HIGH_W          32
    `define GPIO_INT_LEVEL_ACTIVE_HIGH_R          31:0

`define GPIO_INT_MODE    8'h28
    `define GPIO_INT_MODE_EDGE_DEFAULT    0
    `define GPIO_INT_MODE_EDGE_B          0
    `define GPIO_INT_MODE_EDGE_T          31
    `define GPIO_INT_MODE_EDGE_W          32
    `define GPIO_INT_MODE_EDGE_R          31:0


module gpio_top_module(
 // Inputs 
     input          clk_i 
    ,input          rst_i 
    ,input          s_axi_awvalid_i 
    ,input  [31:0]  s_axi_awaddr_i 
    ,input          s_axi_wvalid_i 
    ,input  [31:0]  s_axi_wdata_i 
    ,input  [3:0]   s_axi_wstrb_i 
    ,input          s_axi_bready_i 
    ,input          s_axi_arvalid_i 
    ,input  [31:0]  s_axi_araddr_i 
    ,input          s_axi_rready_i 
    ,input  [31:0]  gpio_input_i 
 
    // Outputs 
    ,output         s_axi_awready_o 
    ,output         s_axi_wready_o 
    ,output         s_axi_bvalid_o 
    ,output [1:0]   s_axi_bresp_o 
    ,output         s_axi_arready_o 
    ,output         s_axi_rvalid_o 
    ,output [31:0]  s_axi_rdata_o 
    ,output [1:0]   s_axi_rresp_o 
    ,output [31:0]  gpio_output_o 
    ,output [31:0]  gpio_output_enable_o 
    ,output         intr_o
    );

    // retime write data and wstrb
    reg [31:0] wr_data_q;
    reg [3:0]  wstrb_q;
    always@(posedge clk_i or posedge rst_i)
    if(rst_i) begin
        wr_data_q <= 32'b0;
        wstrb_q   <= 4'b0;
    end else begin
        wr_data_q <= s_axi_wdata_i;
        wstrb_q   <= s_axi_wstrb_i;
    end
    
    // WSTRB expansion mask for pipelined operations
    wire [31:0] wstrb_mask_w = {{8{wstrb_q[3]}}, {8{wstrb_q[2]}}, {8{wstrb_q[1]}}, {8{wstrb_q[0]}}};

    // accept logic - FIXED AXI HAZARD (Wait for both AW and W valid)
    assign s_axi_arready_o = ~s_axi_rvalid_o;
    assign s_axi_awready_o = ~s_axi_bvalid_o && s_axi_awvalid_i && s_axi_wvalid_i;
    assign s_axi_wready_o  = s_axi_awready_o;
    
    wire read_en_w  = s_axi_arvalid_i & s_axi_arready_o;
    wire write_en_w = s_axi_awvalid_i & s_axi_wvalid_i & s_axi_awready_o;
    
    // gpio_direction_output [internal] - ADDED WSTRB SUPPORT
    reg [31:0]  gpio_direction_output_q;
    always@(posedge clk_i or posedge rst_i)
        if(rst_i)
            gpio_direction_output_q <= 32'd`GPIO_DIRECTION_OUTPUT_DEFAULT;
        else if(write_en_w && (s_axi_awaddr_i[7:0] == `GPIO_DIRECTION)) begin
            if (s_axi_wstrb_i[0]) gpio_direction_output_q[7:0]   <= s_axi_wdata_i[7:0];
            if (s_axi_wstrb_i[1]) gpio_direction_output_q[15:8]  <= s_axi_wdata_i[15:8];
            if (s_axi_wstrb_i[2]) gpio_direction_output_q[23:16] <= s_axi_wdata_i[23:16];
            if (s_axi_wstrb_i[3]) gpio_direction_output_q[31:24] <= s_axi_wdata_i[31:24];
        end
    
    
    // register gpio output
    reg gpio_output_wr_q;
    always @ (posedge clk_i or posedge rst_i)
    if (rst_i) gpio_output_wr_q <= 1'b0;
    else if (write_en_w && (s_axi_awaddr_i[7:0] == `GPIO_OUTPUT)) gpio_output_wr_q <= 1'b1;
    else gpio_output_wr_q <= 1'b0;

    // gpio_output_data [external]
    wire [31:0]  gpio_output_data_out_w = wr_data_q[`GPIO_OUTPUT_DATA_R];
    
    // register gpio output set
    reg gpio_output_set_wr_q;
    always@(posedge clk_i or posedge rst_i)
    if(rst_i) gpio_output_set_wr_q <= 1'b0;
    else if(write_en_w && (s_axi_awaddr_i[7:0]==`GPIO_OUTPUT_SET)) gpio_output_set_wr_q <= 1'b1;
    else gpio_output_set_wr_q <= 1'b0;
    
    // Apply WSTRB Mask to SET and CLR data
    wire [31:0]  gpio_output_set_data_out_w = wr_data_q[`GPIO_OUTPUT_SET_DATA_R] & wstrb_mask_w;
    
    // register gpio output clear
    reg gpio_output_clr_wr_q;
    always@(posedge clk_i or posedge rst_i)
    if(rst_i) gpio_output_clr_wr_q <= 1'b0;
    else if(write_en_w && (s_axi_awaddr_i[7:0] == `GPIO_OUTPUT_CLR)) gpio_output_clr_wr_q <= 1'b1;
    else gpio_output_clr_wr_q <= 1'b0;
    
    wire [31:0] gpio_output_clr_data_out_w = wr_data_q[`GPIO_OUTPUT_CLR_DATA_R] & wstrb_mask_w;

    // register gpio int mask enable - ADDED WSTRB SUPPORT
    reg [31:0] gpio_int_mask_enable_q;
    always @(posedge clk_i or posedge rst_i)
    if(rst_i) 
        gpio_int_mask_enable_q <= 32'b`GPIO_INT_MASK_ENABLE_DEFAULT;
    else if(write_en_w && (s_axi_awaddr_i[7:0] == `GPIO_INT_MASK)) begin
        if (s_axi_wstrb_i[0]) gpio_int_mask_enable_q[7:0]   <= s_axi_wdata_i[7:0];
        if (s_axi_wstrb_i[1]) gpio_int_mask_enable_q[15:8]  <= s_axi_wdata_i[15:8];
        if (s_axi_wstrb_i[2]) gpio_int_mask_enable_q[23:16] <= s_axi_wdata_i[23:16];
        if (s_axi_wstrb_i[3]) gpio_int_mask_enable_q[31:24] <= s_axi_wdata_i[31:24];
    end
    wire [31:0] gpio_int_mask_enable_out_w = gpio_int_mask_enable_q;
    
    // register gpio_int_set
    reg gpio_int_set_wr_q;
    always @(posedge clk_i or posedge rst_i)
    if(rst_i) gpio_int_set_wr_q <= 1'b0;
    else if(write_en_w && (s_axi_awaddr_i[7:0] == `GPIO_INT_SET)) gpio_int_set_wr_q <= 1'b1;
    else gpio_int_set_wr_q <= 1'b0;
    
    // gpio int set sw irq (WSTRB applied)
    wire [31:0] gpio_int_set_sw_irq_out_w = wr_data_q[`GPIO_INT_SET_SW_IRQ_R] & wstrb_mask_w;
    
    // Register gpio int clr
    reg gpio_int_clr_wr_q;
    always @ (posedge clk_i or posedge rst_i)
    if(rst_i) gpio_int_clr_wr_q <= 1'b0;
    else if(write_en_w && (s_axi_awaddr_i [7:0] == `GPIO_INT_CLR)) gpio_int_clr_wr_q <= 1'b1;
    else gpio_int_clr_wr_q <= 1'b0;
    
    // gpio int clr ack (WSTRB applied)
    wire[31:0] gpio_int_clr_ack_out_w = wr_data_q[`GPIO_INT_CLR_ACK_R] & wstrb_mask_w;

    // gpio int level active high - ADDED WSTRB SUPPORT
    reg[31:0] gpio_int_level_active_high_q;
    always @(posedge clk_i or posedge rst_i)
    if(rst_i) 
        gpio_int_level_active_high_q <= 32'd`GPIO_INT_LEVEL_ACTIVE_HIGH_DEFAULT;
    else if(write_en_w && (s_axi_awaddr_i[7:0] == `GPIO_INT_LEVEL)) begin
        if (s_axi_wstrb_i[0]) gpio_int_level_active_high_q[7:0]   <= s_axi_wdata_i[7:0];
        if (s_axi_wstrb_i[1]) gpio_int_level_active_high_q[15:8]  <= s_axi_wdata_i[15:8];
        if (s_axi_wstrb_i[2]) gpio_int_level_active_high_q[23:16] <= s_axi_wdata_i[23:16];
        if (s_axi_wstrb_i[3]) gpio_int_level_active_high_q[31:24] <= s_axi_wdata_i[31:24];
    end
    wire [31:0] gpio_int_level_active_high_out_w = gpio_int_level_active_high_q;
    
    
    // gpio int mode edge - FIXED BLOCKING ASSIGNMENT & ADDED WSTRB
    reg[31:0] gpio_int_mode_edge_q;
    always@(posedge clk_i or posedge rst_i)
    if(rst_i) 
        gpio_int_mode_edge_q <= 32'd`GPIO_INT_MODE_EDGE_DEFAULT; // Changed '=' to '<='
    else if(write_en_w && (s_axi_awaddr_i[7:0] == `GPIO_INT_MODE)) begin
        if (s_axi_wstrb_i[0]) gpio_int_mode_edge_q[7:0]   <= s_axi_wdata_i[7:0];
        if (s_axi_wstrb_i[1]) gpio_int_mode_edge_q[15:8]  <= s_axi_wdata_i[15:8];
        if (s_axi_wstrb_i[2]) gpio_int_mode_edge_q[23:16] <= s_axi_wdata_i[23:16];
        if (s_axi_wstrb_i[3]) gpio_int_mode_edge_q[31:24] <= s_axi_wdata_i[31:24];
    end
    wire [31:0]  gpio_int_mode_edge_out_w = gpio_int_mode_edge_q;

    wire [31:0]  gpio_input_value_in_w;
    wire [31:0]  gpio_output_data_in_w;
    wire [31:0]  gpio_int_status_raw_in_w;
    
    // Read MUX
    reg [31:0] data_r;
    always@*
    begin
        data_r = 32'b0;
        case(s_axi_araddr_i[7:0])
        `GPIO_DIRECTION:  data_r[`GPIO_DIRECTION_OUTPUT_R]      = gpio_direction_output_q;
        `GPIO_INPUT:      data_r[`GPIO_INPUT_VALUE_R]           = gpio_input_value_in_w;
        `GPIO_OUTPUT:     data_r[`GPIO_OUTPUT_DATA_R]           = gpio_output_data_in_w;
        `GPIO_INT_MASK:   data_r[`GPIO_INT_MASK_ENABLE_R]       = gpio_int_mask_enable_q;
        `GPIO_INT_STATUS: data_r[`GPIO_INT_STATUS_RAW_R]        = gpio_int_status_raw_in_w;
        `GPIO_INT_LEVEL:  data_r[`GPIO_INT_LEVEL_ACTIVE_HIGH_R] = gpio_int_level_active_high_q;
        `GPIO_INT_MODE:   data_r[`GPIO_INT_MODE_EDGE_R]         = gpio_int_mode_edge_q;
         default:         data_r = 32'b0;
         endcase
    end 
        
    // RVALID
    reg rvalid_q;
    always@(posedge clk_i or posedge rst_i)
    if(rst_i) rvalid_q <= 1'b0;
    else if(read_en_w) rvalid_q <= 1'b1;
    else if(s_axi_rready_i) rvalid_q <= 1'b0;
    
    assign s_axi_rvalid_o = rvalid_q;
    
    // retime read response
    reg [31:0] rd_data_q;
    always@(posedge clk_i or posedge rst_i)
    if(rst_i) rd_data_q <= 32'b0;
    else if(!s_axi_rvalid_o || s_axi_rready_i) rd_data_q <= data_r;
    
    assign s_axi_rdata_o = rd_data_q;
    assign s_axi_rresp_o = 2'b0;
    
    // Bvalid
    reg bvalid_q;
    always @ (posedge clk_i or posedge rst_i)
    if (rst_i) bvalid_q <= 1'b0;
    else if (write_en_w) bvalid_q <= 1'b1;
    else if (s_axi_bready_i) bvalid_q <= 1'b0; 
    
    assign s_axi_bvalid_o = bvalid_q;
    assign s_axi_bresp_o = 2'b0;
    
    wire gpio_output_wr_req_w     = gpio_output_wr_q;
    wire gpio_output_set_wr_req_w = gpio_output_set_wr_q;
    wire gpio_output_clr_wr_req_w = gpio_output_clr_wr_q;
    wire gpio_int_set_wr_req_w    = gpio_int_set_wr_q;
    wire gpio_int_clr_wr_req_w    = gpio_int_clr_wr_q;
    
    // Inputs (CDC Synchronizers)
    reg[31:0] input_p;
    reg [31:0] input_q;
    always@(posedge clk_i or posedge rst_i)
    if(rst_i) begin
        input_p <= 32'b0;
        input_q <= gpio_input_i;
    end else begin
        input_q <= input_p;
        input_p <= gpio_input_i;
    end 
    assign gpio_input_value_in_w = input_q;
    
    // outputs - ADDED WSTRB SAFEGUARD FOR DIRECT WRITE
    reg [31:0] output_q;
    reg [31:0] output_p;
    always @(*) begin
        output_p = output_q;
        if(gpio_output_set_wr_req_w) 
            output_p = output_q | gpio_output_set_data_out_w;
        else if(gpio_output_clr_wr_req_w) 
            output_p = output_q & ~gpio_output_clr_data_out_w;
        else if(gpio_output_wr_req_w) begin
            if (wstrb_q[0]) output_p[7:0]   = gpio_output_data_out_w[7:0];
            if (wstrb_q[1]) output_p[15:8]  = gpio_output_data_out_w[15:8];
            if (wstrb_q[2]) output_p[23:16] = gpio_output_data_out_w[23:16];
            if (wstrb_q[3]) output_p[31:24] = gpio_output_data_out_w[31:24];
        end
    end
    
    always@(posedge clk_i or posedge rst_i)
    if(rst_i) output_q <= 32'b0;
    else output_q <= output_p;
    
    assign gpio_output_o = output_q;
    assign gpio_output_data_in_w = output_q; // Expose to read mux
    
    // Interrupts - FIXED STICKY HAZARD
    reg [31:0] interrupt_q;
    reg [31:0] interrupt_p;
    reg [31:0] prev_q;
    
    always@(posedge clk_i or posedge rst_i)
    if(rst_i) prev_q <= 32'b0; 
    else prev_q <= gpio_input_value_in_w;
    
    wire [31:0] active_low_w   = (~gpio_int_level_active_high_out_w);
    wire [31:0] falling_edge_w = (~gpio_int_level_active_high_out_w);
    wire [31:0] level_mask_w   = (~gpio_int_mode_edge_out_w);
    wire [31:0] edge_mask_w    = gpio_int_mode_edge_out_w;
    wire [31:0] level_active_w = level_mask_w & (gpio_input_value_in_w ^ active_low_w);
    wire [31:0] edge_detect_w  = prev_q ^ gpio_input_value_in_w; 
    wire [31:0] edge_active_w  = (edge_detect_w & (gpio_input_value_in_w ^ falling_edge_w)) & edge_mask_w;
    
    always@(*) begin
        interrupt_p = interrupt_q;
        if(gpio_int_clr_wr_req_w) interrupt_p = interrupt_p & ~gpio_int_clr_ack_out_w;
        // new interrupts
        interrupt_p = interrupt_p | level_active_w | edge_active_w;
        if(gpio_int_set_wr_req_w) interrupt_p = interrupt_p | gpio_int_set_sw_irq_out_w;
    end   
    always@(posedge clk_i or posedge rst_i)
    if (rst_i) begin
        interrupt_q <= 32'b0;
    end else begin
        interrupt_q <= interrupt_p;
    end    
    assign gpio_int_status_raw_in_w = interrupt_q;  
    // Corrected Interrupt Output Logic: Combinatorial OR-Reduction of masked interrupts
    reg intr_q;
    always @(posedge clk_i or posedge rst_i)
        if (rst_i) intr_q <= 1'b0;
        else       intr_q <= |(interrupt_q & gpio_int_mask_enable_out_w);
    
    assign intr_o = intr_q;   
 // assignments
    assign gpio_output_enable_o = gpio_direction_output_q;
         
endmodule


