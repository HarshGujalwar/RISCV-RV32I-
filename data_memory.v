`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 19.03.2026 00:00:13
// Design Name: 
// Module Name: data_memory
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

module data_memory_axi (

    input          clk,
    input          rst,

    // WRITE ADDRESS CHANNEL
    input   [31:0] axi_awaddr,
    input          axi_awvalid,
    output wire    axi_awready,      // FIXED: wire, not reg

    // WRITE DATA CHANNEL
    input   [31:0] axi_wdata,
    input   [3:0]  axi_wstrb,
    input          axi_wvalid,
    output wire    axi_wready,       // FIXED: wire, not reg

    // WRITE RESPONSE CHANNEL
    output reg [1:0] axi_bresp,
    output reg       axi_bvalid,
    input            axi_bready,

    // READ ADDRESS CHANNEL
    input  [31:0] axi_araddr,
    input         axi_arvalid,
    output wire   axi_arready,       // FIXED: wire, not reg

    // READ DATA CHANNEL
    output reg  [31:0] axi_rdata,
    output reg  [1:0]  axi_rresp,
    output reg         axi_rvalid,
    input              axi_rready
);

(* ram_style = "block" *) reg [31:0] mem [0:255];

/////////////////////////////////////////////////////
// INIT
/////////////////////////////////////////////////////

integer i;
initial begin
    mem[0] = 32'h11110000;
    mem[1] = 32'h00001111;
    for (i = 2; i < 256; i = i + 1)
        mem[i] = 32'h0;
end

/////////////////////////////////////////////////////
// INTERNAL REGISTERS
/////////////////////////////////////////////////////

reg [31:0] awaddr_reg;
reg        aw_valid_reg;

reg [31:0] wdata_reg;
reg [3:0]  wstrb_reg;
reg        w_valid_reg;

wire [7:0] waddr = awaddr_reg[9:2];
wire [7:0] raddr = axi_araddr[9:2];

/////////////////////////////////////////////////////
// COMBINATORIAL READY SIGNALS (FIXED)
// Driven combinatorially so master sees readiness
// in the same cycle - no 1-cycle lag from flopping.
/////////////////////////////////////////////////////

assign axi_awready = !aw_valid_reg && !rst;
assign axi_wready  = !w_valid_reg  && !rst;
assign axi_arready = !axi_rvalid   && !rst;

/////////////////////////////////////////////////////
// WRITE LOGIC
/////////////////////////////////////////////////////

always @(posedge clk) begin
    if (rst) begin
        axi_bvalid   <= 0;
        axi_bresp    <= 2'b00;
        aw_valid_reg <= 0;
        w_valid_reg  <= 0;
    end else begin

        /////////////////////////////////////////////////////
        // CAPTURE AW
        /////////////////////////////////////////////////////
        if (axi_awvalid && axi_awready) begin
            awaddr_reg   <= axi_awaddr;
            aw_valid_reg <= 1;
        end

        /////////////////////////////////////////////////////
        // CAPTURE W
        /////////////////////////////////////////////////////
        if (axi_wvalid && axi_wready) begin
            wdata_reg   <= axi_wdata;
            wstrb_reg   <= axi_wstrb;
            w_valid_reg <= 1;
        end

        /////////////////////////////////////////////////////
        // PERFORM WRITE (ONLY WHEN BOTH ARRIVED)
        /////////////////////////////////////////////////////
        if (aw_valid_reg && w_valid_reg && !axi_bvalid) begin

            if (wstrb_reg[0]) mem[waddr][7:0]   <= wdata_reg[7:0];
            if (wstrb_reg[1]) mem[waddr][15:8]  <= wdata_reg[15:8];
            if (wstrb_reg[2]) mem[waddr][23:16] <= wdata_reg[23:16];
            if (wstrb_reg[3]) mem[waddr][31:24] <= wdata_reg[31:24];

            axi_bvalid   <= 1;
            axi_bresp    <= 2'b00; // OKAY

            // Clear flags
            aw_valid_reg <= 0;
            w_valid_reg  <= 0;
        end

        /////////////////////////////////////////////////////
        // B HANDSHAKE
        /////////////////////////////////////////////////////
        if (axi_bvalid && axi_bready) begin
            axi_bvalid <= 0;
        end

    end
end

/////////////////////////////////////////////////////
// READ LOGIC
/////////////////////////////////////////////////////

always @(posedge clk) begin
    if (rst) begin
        axi_rvalid <= 0;
        axi_rdata  <= 0;
        axi_rresp  <= 2'b00;
    end else begin

        if (axi_arvalid && axi_arready) begin
            axi_rdata  <= mem[raddr];
            axi_rvalid <= 1;
            axi_rresp  <= 2'b00;
        end
        else if (axi_rvalid && axi_rready) begin
            axi_rvalid <= 0;
        end

    end
end

endmodule
//module data_memory_axi (


//    input          clk,
//    input          rst,

//    input   [31:0] axi_awaddr,
//    input          axi_awvalid,
//    output reg         axi_awready,
    

//    input   [31:0] axi_wdata,
//    input   [3:0]  axi_wstrb,
//    input          axi_wvalid,
//    output reg     axi_wready,


//    output reg [1:0]axi_bresp,
//    output reg    axi_bvalid,
//    input         axi_bready,


//    input  [31:0] axi_araddr,
//    input         axi_arvalid,
//    output reg    axi_arready,


//    output reg  [31:0] axi_rdata,
//    output reg  [1:0]  axi_rresp,
//    output reg         axi_rvalid,
//    input          axi_rready
//);


//(* ram_style = "block" *) reg [31:0] mem [0:255];

///////////////////////////////////////////////////////
//// MEMORY INITIALIZATION (SIMULATION ONLY)
///////////////////////////////////////////////////////

//integer i;
//initial begin
//    mem[0] = 32'h11110000;
//    mem[1] = 32'h00001111;
//    for (i = 2; i < 256; i = i + 1)
//        mem[i] = 32'h00000000;
//end



//wire [7:0] waddr = axi_awaddr[9:2];
//wire [7:0] raddr = axi_araddr[9:2];

///////////////////////////////////////////////////////
//// WRITE LOGIC
///////////////////////////////////////////////////////

//always @(posedge clk) begin
//    if (rst) begin
//        axi_awready <= 0;
//        axi_wready  <= 0;
//        axi_bvalid  <= 0;
//        axi_bresp   <= 2'b00;
//    end else begin

//        // Accept address + data
//        axi_awready <= axi_awvalid;
//        axi_wready  <= axi_wvalid;

//        // Perform write
//        if (axi_awvalid && axi_wvalid && !axi_bvalid) begin
//            if (axi_wstrb[0]) mem[waddr][7:0]   <= axi_wdata[7:0];
//            if (axi_wstrb[1]) mem[waddr][15:8]  <= axi_wdata[15:8];
//            if (axi_wstrb[2]) mem[waddr][23:16] <= axi_wdata[23:16];
//            if (axi_wstrb[3]) mem[waddr][31:24] <= axi_wdata[31:24];

//            axi_bvalid <= 1;
//            axi_bresp  <= 2'b00; // OKAY
//        end
//        else if (axi_bvalid && axi_bready) begin
//            axi_bvalid <= 0;
//        end
//    end
//end

///////////////////////////////////////////////////////
//// READ LOGIC
///////////////////////////////////////////////////////

//always @(posedge clk) begin
//    if (rst) begin
//        axi_arready <= 0;
//        axi_rvalid  <= 0;
//        axi_rdata   <= 0;
//        axi_rresp   <= 2'b00;
//    end else begin

//        axi_arready <= axi_arvalid;

//        if (axi_arvalid && !axi_rvalid) begin
//            axi_rdata  <= mem[raddr];
//            axi_rvalid <= 1;
//            axi_rresp  <= 2'b00;
//        end
//        else if (axi_rvalid && axi_rready) begin
//            axi_rvalid <= 0;
//        end
//    end
//end

//endmodule