//`timescale 1ns / 1ps
////////////////////////////////////////////////////////////////////////////////////
//// Company: 
//// Engineer: 
//// 
//// Create Date: 18.03.2026 11:54:31
//// Design Name: 
//// Module Name: chacha20_axi_top
//// Project Name: 
//// Target Devices: 
//// Tool Versions: 
//// Description: 
//// 
//// Dependencies: 
//// 
//// Revision:
//// Revision 0.01 - File Created
//// Additional Comments:
//// 
////////////////////////////////////////////////////////////////////////////////////
`include "chacha20_axi_map.vh"

module chacha20_axi_top (

    input  wire        clk_sys,
    input  wire        axi_rst,


    // Read Address Channel
    input  wire [31:0] axi_araddr,
    input  wire        axi_arvalid,
    output reg         axi_arready,

    // Read Data Channel
    output reg  [31:0] axi_rdata,
    output reg  [1:0]  axi_rresp,
    output reg         axi_rvalid,
    input  wire        axi_rready,

    // Write Address Channel
    input  wire [31:0] axi_awaddr,
    input  wire        axi_awvalid,
    output reg         axi_awready,

    // Write Data Channel
    input  wire [31:0] axi_wdata,
    input  wire [3:0]  axi_wstrb,
    input  wire        axi_wvalid,
    output reg         axi_wready,

    // Write Response Channel
    output reg  [1:0]  axi_bresp,
    output reg         axi_bvalid,
    input  wire        axi_bready,

    // Interrupt
    output wire        chacha_intr
);

    wire clk = clk_sys;
    wire rst = axi_rst;

    // =========================================================
    // Internal Signals (Converted Interface)
    // =========================================================
    reg        write_en;
    reg [31:0] write_addr;
    reg [31:0] write_data;

    reg        read_en;
    reg [31:0] read_addr;
    reg [31:0] read_data;

    // =========================================================
    // AXI WRITE LOGIC 
    // =========================================================
    always @(posedge clk) begin
        if (rst) begin
            axi_awready <= 0;
            axi_wready  <= 0;
            axi_bvalid  <= 0;
            axi_bresp   <= 2'b00;
            write_en    <= 0;
        end else begin
            // 1. Clear write_en pulse automatically
            write_en <= 0;

            // 2. Address & Data Handshake
            // Only accept new data if we aren't currently waiting for a BREADY response
            if (!axi_awready && axi_awvalid && !axi_wready && axi_wvalid && !axi_bvalid) begin
                axi_awready <= 1;
                axi_wready  <= 1;

                write_en    <= 1;
                write_addr  <= axi_awaddr;
                write_data  <= axi_wdata;
            end else begin
                // Drop ready signals after 1 clock cycle
                axi_awready <= 0;
                axi_wready  <= 0;
            end

            // 3. Write Response Handshake
            if (write_en) begin
                axi_bvalid <= 1;
                axi_bresp  <= 2'b00; // OKAY
            end else if (axi_bvalid && axi_bready) begin
                axi_bvalid <= 0;
            end
        end
    end

    // =========================================================
    // AXI READ LOGIC
    // =========================================================
    always @(posedge clk) begin
        if (rst) begin
            axi_arready <= 0;
            axi_rvalid  <= 0;
            axi_rresp   <= 2'b00;
            read_en     <= 0;
        end else begin
            // 1. Clear read_en pulse automatically
            read_en <= 0;

            // 2. Address Handshake
            // Only accept address if we are not currently holding valid read data
            if (!axi_arready && axi_arvalid && !axi_rvalid) begin
                axi_arready <= 1;
                read_en     <= 1;
                read_addr   <= axi_araddr;
            end else begin
                axi_arready <= 0;
            end

            // 3. Read Data Handshake
            if (read_en) begin
                axi_rvalid <= 1;
                axi_rdata  <= read_data; // Purely combinational from read_addr
                axi_rresp  <= 2'b00;
            end else if (axi_rvalid && axi_rready) begin
                axi_rvalid <= 0;
            end
        end
    end
    // =========================================================
    // ORIGINAL REGISTER LOGIC 
    // =========================================================

    reg [31:0] key_reg     [0:7];
    reg [31:0] nonce_reg   [0:2];
    reg [31:0] counter_reg;
    reg [31:0] data_in_reg [0:15];

    reg start_trigger;
    reg int_enable;

    wire status_busy;
    wire status_done;

    wire [511:0] data_out_flat;
    wire [31:0]  data_out_arr [0:15];

    wire [255:0] key_flat;
    wire [95:0]  nonce_flat;
    wire [511:0] data_in_flat;

    genvar g;

    generate
        for (g=0; g<8; g=g+1)begin: input_key
            assign key_flat[g*32 +: 32] = key_reg[g];
        end
        for (g=0; g<3; g=g+1)begin: nonce
            assign nonce_flat[g*32 +: 32] = nonce_reg[g];
        end
        for (g=0; g<16; g=g+1)begin: data_in
            assign data_in_flat[g*32 +: 32] = data_in_reg[g];
        end
        for (g=0; g<16; g=g+1)begin: data_out
            assign data_out_arr[g] = data_out_flat[g*32 +: 32];
        end
    endgenerate

    chacha20_core u_core (
        .clk(clk),
        .rst(rst),
        .start_trigger(start_trigger),
        .status_busy(status_busy),
        .status_done(status_done),
        .key_in_flat(key_flat),
        .nonce_in_flat(nonce_flat),
        .counter_in(counter_reg),
        .data_in_flat(data_in_flat),
        .data_out_flat(data_out_flat)
    );

    wire [7:0] w_offset = write_addr[9:2];
    wire [7:0] r_offset = read_addr[9:2];

    // WRITE REGISTERS
    always @(posedge clk) begin
        if (rst) begin
            start_trigger <= 0;
            int_enable    <= 0;
            counter_reg   <= 0;
        end else begin
            start_trigger <= 0;

            if (write_en) begin
                if (w_offset == `CHACHA_WORD_CONTROL) begin
                    if (write_data[0])
                        start_trigger <= 1;
                    int_enable <= write_data[1];
                end
                else if (w_offset == `CHACHA_WORD_COUNTER)
                    counter_reg <= write_data;

                else if (w_offset >= `CHACHA_WORD_KEY_START &&
                         w_offset <= `CHACHA_WORD_KEY_END)
                    key_reg[w_offset - `CHACHA_WORD_KEY_START] <= write_data;

                else if (w_offset >= `CHACHA_WORD_NONCE_START &&
                         w_offset <= `CHACHA_WORD_NONCE_END)
                    nonce_reg[w_offset - `CHACHA_WORD_NONCE_START] <= write_data;

                else if (w_offset >= `CHACHA_WORD_DIN_START &&
                         w_offset <= `CHACHA_WORD_DIN_END)
                    data_in_reg[w_offset - `CHACHA_WORD_DIN_START] <= write_data;
            end
        end
    end

    // READ REGISTERS
    always @(*) begin
        read_data = 32'h0;

        if (r_offset == `CHACHA_WORD_STATUS) begin
            read_data[0] = status_busy;
            read_data[1] = status_done;
        end
        else if (r_offset >= `CHACHA_WORD_DOUT_START &&
                 r_offset <= `CHACHA_WORD_DOUT_END) begin
            read_data = data_out_arr[r_offset - `CHACHA_WORD_DOUT_START];
        end
    end

    assign chacha_intr = status_done & int_enable;

endmodule