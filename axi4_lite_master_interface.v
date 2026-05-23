`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 30.03.2026 19:18:24
// Design Name: 
// Module Name: axi4_lite_master_interface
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

//module axi4_lite_master_interface #(
//    parameter ADDR_WIDTH = 32,
//    parameter DATA_WIDTH = 32
//)(
//    input clk,
//    input rst,

//    // WRITE INTERFACE
//    input write_start,
//    input [ADDR_WIDTH-1:0] write_addr,
//    input [DATA_WIDTH-1:0] write_data,
//    input [3:0] write_strobe,
//    (* keep = "true", mark_debug = "true" *) output reg write_busy,

//    // READ INTERFACE
//    input read_start,
//    input [ADDR_WIDTH-1:0] read_addr,
//    output reg [DATA_WIDTH-1:0] read_data,
//    (* keep = "true", mark_debug = "true" *) output reg read_busy,

//    ////////////////////////////////////////////////
//    // AXI WRITE CHANNELS
//    ////////////////////////////////////////////////

//    output reg [ADDR_WIDTH-1:0] M_AXI_AWADDR,
//    (* keep = "true", mark_debug = "true" *) output reg M_AXI_AWVALID,
//    input M_AXI_AWREADY,

//    output reg [DATA_WIDTH-1:0] M_AXI_WDATA,
//    output reg [3:0] M_AXI_WSTRB,
//    (* keep = "true", mark_debug = "true" *) output reg M_AXI_WVALID,
//    input M_AXI_WREADY,

//    input [1:0] M_AXI_BRESP,
//    input M_AXI_BVALID,
//    (* keep = "true", mark_debug = "true" *) output reg M_AXI_BREADY,

//    ////////////////////////////////////////////////
//    // AXI READ CHANNELS
//    ////////////////////////////////////////////////

//    output reg [ADDR_WIDTH-1:0] M_AXI_ARADDR,
//    (* keep = "true", mark_debug = "true" *) output reg M_AXI_ARVALID,
//    input M_AXI_ARREADY,

//    input [DATA_WIDTH-1:0] M_AXI_RDATA,
//    input [1:0] M_AXI_RRESP,
//    input M_AXI_RVALID,
//    (* keep = "true", mark_debug = "true" *) output reg M_AXI_RREADY
//);

//    //////////////////////////////////////////////////
//    // INPUT BUFFERS
//    //////////////////////////////////////////////////
    
//    (* keep = "true", mark_debug = "true" *) reg [ADDR_WIDTH-1:0] buf_write_addr;
//    (* keep = "true", mark_debug = "true" *) reg [DATA_WIDTH-1:0] buf_write_data;
//    (* keep = "true", mark_debug = "true" *) reg [3:0] buf_write_strobe;
//    (* keep = "true", mark_debug = "true" *) reg [ADDR_WIDTH-1:0] buf_read_addr;
//    (* keep = "true", mark_debug = "true" *) reg write_req;
//    (* keep = "true", mark_debug = "true" *) reg read_req;

//    always @(posedge clk) begin
//        if (rst) begin
//            buf_write_addr   <= 0;
//            buf_write_data   <= 0;
//            buf_write_strobe <= 0;
//            buf_read_addr    <= 0;
//        end
//        else begin
//            if (write_start) begin
//                buf_write_addr   <= write_addr;
//                buf_write_data   <= write_data;
//                buf_write_strobe <= write_strobe;
//            end
    
//            if (read_start)
//                buf_read_addr <= read_addr;
//        end
//    end
    
//    localparam W_IDLE = 2'b00;
//    localparam W_ADDR = 2'b01;
//   // localparam W_WAIT = 2'b10;
//    localparam W_RESP = 2'b10;
    
//    (* keep = "true", mark_debug = "true" *) reg [1:0] w_state;
//    (* keep = "true" *) reg [1:0] w_next;
    
        
//    localparam R_IDLE = 2'b00;
//    localparam R_ADDR = 2'b01;
//    localparam R_DATA = 2'b10;
    
//    (* keep = "true", mark_debug = "true" *) reg [1:0] r_state;
//    (* keep = "true" *) reg [1:0] r_next;
    

//    //////////////////////////////////////////////////
//    // WRITE FSM
//    //////////////////////////////////////////////////
    

    
//    //state logic for write
//    always @(posedge clk) begin
//        if (rst)
//            w_state <= W_IDLE;
//        else
//            w_state <= w_next;
//    end
    
    
//    //next_state logic for write
//    always @(*) begin
        
//        write_busy = 0;
//        M_AXI_AWADDR = 0;
//        M_AXI_AWVALID = 0;
//        M_AXI_WDATA = 0;
//        M_AXI_WSTRB = 4'hF;
//        M_AXI_WVALID = 0;
//        M_AXI_BREADY = 0;
//        w_next = w_state;
        
//        case (w_state)
    
//            W_IDLE:begin 
//                        if(write_start)
//                            w_next = W_ADDR ;
//                    end
//            W_ADDR:begin
//                        write_busy = 1;
        
//                        M_AXI_AWADDR = buf_write_addr;
//                        M_AXI_AWVALID = 1;
           
//                        M_AXI_WDATA = buf_write_data;
//                        M_AXI_WSTRB = buf_write_strobe;
//                        M_AXI_WVALID = 1;
//                        if (M_AXI_AWREADY && M_AXI_WREADY) 
//                            w_next = W_RESP; 
//                    end
////           
    
//            W_RESP:begin
//                        write_busy = 1;
//                        M_AXI_BREADY = 1;
//                        if(M_AXI_BVALID)
//                            w_next = W_IDLE;
//                   end
                    
//            default:
//                w_next = W_IDLE;
//        endcase
//    end


//    //////////////////////////////////////////////////
//    // READ FSM
//    //////////////////////////////////////////////////

    
//    always @(posedge clk) begin
//        if (rst)
//            r_state <= R_IDLE;
//        else
//        begin
//            r_state <= r_next;
            
////            if(r_state == R_ADDR)begin
////                M_AXI_ARADDR <= buf_read_addr;
////            end
            
//            if(r_state == R_DATA)
//                read_data <= M_AXI_RDATA;
//         end
//    end

//    always @(*) begin
        
//        read_busy = 0;
//        M_AXI_ARADDR = 0;
//        M_AXI_ARVALID = 0;
//        M_AXI_RREADY = 0;
//        r_next = r_state;
        
//        case (r_state)
    
//            R_IDLE:begin
//                        read_busy = 0;
//                        if(read_start) 
//                            r_next = R_ADDR; 
//                   end
//            R_ADDR: begin
//                        read_busy = 1;
//                        M_AXI_ARVALID = 1;
//                        M_AXI_ARADDR = buf_read_addr;
            
//                // ARVALID handled in sequential block
//                        if (M_AXI_ARREADY)
//                            r_next = R_DATA;
//                    end
                    
//            R_DATA:begin
//                        read_busy = 1;
//                        M_AXI_RREADY = 1;
//                        if(M_AXI_RVALID)begin
//                            r_next = R_IDLE;
//                        end
//                    end
//            default:
//                r_next = R_IDLE;
//        endcase
//    end
    
//endmodule


module axi4_lite_master_interface #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
)(
    input clk,
    input rst,

    // WRITE INTERFACE
    input write_start,
    input [ADDR_WIDTH-1:0] write_addr,
    input [DATA_WIDTH-1:0] write_data,
    input [3:0] write_strobe,
    (* keep = "true", mark_debug = "true" *) output reg write_busy,

    // READ INTERFACE
    input read_start,
    input [ADDR_WIDTH-1:0] read_addr,
    output reg [DATA_WIDTH-1:0] read_data,
    (* keep = "true", mark_debug = "true" *) output reg read_busy,

    ////////////////////////////////////////////////
    // AXI WRITE CHANNELS
    ////////////////////////////////////////////////
    output reg [ADDR_WIDTH-1:0] M_AXI_AWADDR,
    (* keep = "true", mark_debug = "true" *) output reg M_AXI_AWVALID,
    input M_AXI_AWREADY,

    output reg [DATA_WIDTH-1:0] M_AXI_WDATA,
    output reg [3:0] M_AXI_WSTRB,
    (* keep = "true", mark_debug = "true" *) output reg M_AXI_WVALID,
    input M_AXI_WREADY,

    input [1:0] M_AXI_BRESP,
    input M_AXI_BVALID,
    (* keep = "true", mark_debug = "true" *) output reg M_AXI_BREADY,

    ////////////////////////////////////////////////
    // AXI READ CHANNELS
    ////////////////////////////////////////////////
    output reg [ADDR_WIDTH-1:0] M_AXI_ARADDR,
    (* keep = "true", mark_debug = "true" *) output reg M_AXI_ARVALID,
    input M_AXI_ARREADY,

    input [DATA_WIDTH-1:0] M_AXI_RDATA,
    input [1:0] M_AXI_RRESP,
    input M_AXI_RVALID,
    (* keep = "true", mark_debug = "true" *) output reg M_AXI_RREADY
);

    // States
    localparam W_IDLE = 2'b00;
    localparam W_TRAN = 2'b01; // Transmitting Address & Data
    localparam W_RESP = 2'b10; // Waiting for Response

    localparam R_IDLE = 2'b00;
    localparam R_ADDR = 2'b01;
    localparam R_DATA = 2'b10;

    reg [1:0] w_state;
    reg [1:0] r_state;

    //////////////////////////////////////////////////
    // WRITE FSM (Synchronous, Registered Outputs)
    //////////////////////////////////////////////////
    always @(posedge clk) begin
        if (rst) begin
            w_state       <= W_IDLE;
            write_busy    <= 0;
            M_AXI_AWVALID <= 0;
            M_AXI_WVALID  <= 0;
            M_AXI_BREADY  <= 0;
            M_AXI_AWADDR  <= 0;
            M_AXI_WDATA   <= 0;
            M_AXI_WSTRB   <= 0;
        end else begin
            case (w_state)
                W_IDLE: begin
                    if (write_start) begin
                        w_state       <= W_TRAN;
                        write_busy    <= 1;
                        
                        // Latch inputs ONLY once at the start
                        M_AXI_AWADDR  <= write_addr;
                        M_AXI_WDATA   <= write_data;
                        M_AXI_WSTRB   <= write_strobe;
                        
                        // Assert Valids
                        M_AXI_AWVALID <= 1;
                        M_AXI_WVALID  <= 1;
                        M_AXI_BREADY  <= 0;
                    end else begin
                        write_busy <= 0;
                    end
                end

                W_TRAN: begin
                    // Clear AWVALID independently when AWREADY is seen
                    if (M_AXI_AWREADY && M_AXI_AWVALID) begin
                        M_AXI_AWVALID <= 0;
                    end
                    
                    // Clear WVALID independently when WREADY is seen
                    if (M_AXI_WREADY && M_AXI_WVALID) begin
                        M_AXI_WVALID <= 0;
                    end

                    // Once BOTH valids have been cleared (handshakes complete)
                    if ((!M_AXI_AWVALID || M_AXI_AWREADY) && (!M_AXI_WVALID || M_AXI_WREADY)) begin
                        w_state      <= W_RESP;
                        M_AXI_BREADY <= 1; // Prepare to receive response
                    end
                end

                W_RESP: begin
                    if (M_AXI_BVALID && M_AXI_BREADY) begin
                        M_AXI_BREADY <= 0;
                        write_busy   <= 0; // Transaction complete
                        w_state      <= W_IDLE;
                    end
                end
                
                default: w_state <= W_IDLE;
            endcase
        end
    end

    //////////////////////////////////////////////////
    // READ FSM (Synchronous, Registered Outputs)
    //////////////////////////////////////////////////
    always @(posedge clk) begin
        if (rst) begin
            r_state       <= R_IDLE;
            read_busy     <= 0;
            M_AXI_ARVALID <= 0;
            M_AXI_RREADY  <= 0;
            M_AXI_ARADDR  <= 0;
            read_data     <= 0;
        end else begin
            case (r_state)
                R_IDLE: begin
                    if (read_start) begin
                        r_state       <= R_ADDR;
                        read_busy     <= 1;
                        M_AXI_ARADDR  <= read_addr; // Latch address
                        M_AXI_ARVALID <= 1;
                    end else begin
                        read_busy <= 0;
                    end
                end

                R_ADDR: begin
                    if (M_AXI_ARREADY && M_AXI_ARVALID) begin
                        M_AXI_ARVALID <= 0;
                        M_AXI_RREADY  <= 1; // Prepare for data phase
                        r_state       <= R_DATA;
                    end
                end

                R_DATA: begin
                    if (M_AXI_RVALID && M_AXI_RREADY) begin
                        read_data    <= M_AXI_RDATA; // Capture data
                        M_AXI_RREADY <= 0;
                        read_busy    <= 0; // Transaction complete
                        r_state      <= R_IDLE;
                    end
                end
                
                default: r_state <= R_IDLE;
            endcase
        end
    end

endmodule
