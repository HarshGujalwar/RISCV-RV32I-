`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 30.03.2026 19:20:26
// Design Name: 
// Module Name: axi4_lite_interconnect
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

module axi4_lite_interconnect #(
    parameter ADDR_WIDTH = `ADDR_WIDTH,
    parameter DATA_WIDTH = `DATA_WIDTH,
    parameter SLAVE_NUM  = `SLAVE_NUM,

    parameter [SLAVE_NUM*ADDR_WIDTH-1:0] SLAVE_BASE_ADDR = `SLAVE_BASE_ADDR_MAP,
    parameter [SLAVE_NUM*ADDR_WIDTH-1:0] SLAVE_ADDR_MASK = `SLAVE_ADDR_MASK_MAP
    )(
            input clk,
            input rst,  
            
            //Outputs from AXI_MASTER_INTERFACE = Inputs to AXI Interconnect
            
            //Input to Master to SLAVE Routing Network           
            input [ADDR_WIDTH-1:0] M_AXI_ARADDR,
            input M_AXI_RREADY,
            input M_AXI_ARVALID,
            input [ADDR_WIDTH-1:0] M_AXI_AWADDR,
            input M_AXI_AWVALID,
            input [DATA_WIDTH-1:0] M_AXI_WDATA,
            input M_AXI_WVALID,
            input [3:0] M_AXI_WSTRB,
            input M_AXI_BREADY,
            

            
            //Output to MASTER to SLAVE Routing Network (Outputs from AXI Interconnect) = Inputs to AXI_SLAVE_INTERFACE
            
            output  [SLAVE_NUM*ADDR_WIDTH-1:0] S_AXI_AWADDR,
            output  [SLAVE_NUM-1:0]            S_AXI_AWVALID,
            output  [SLAVE_NUM*DATA_WIDTH-1:0] S_AXI_WDATA,
            output  [SLAVE_NUM*4-1:0]          S_AXI_WSTRB,
            output  [SLAVE_NUM-1:0]            S_AXI_WVALID,
            output  [SLAVE_NUM-1:0]            S_AXI_BREADY,      
            output  [SLAVE_NUM*ADDR_WIDTH-1:0] S_AXI_ARADDR,
            output  [SLAVE_NUM-1:0]            S_AXI_ARVALID,
            output  [SLAVE_NUM-1:0]            S_AXI_RREADY,
           
           //Outputs from AXI_SLAVE_INTERFACE = Input to SLAVE TO MASTER ROUTING NETWORK (Input to AXI Interconnect)
            input  [SLAVE_NUM-1:0]            S_AXI_AWREADY,
            input  [SLAVE_NUM-1:0]            S_AXI_WREADY,
            input  [SLAVE_NUM*2-1:0]          S_AXI_BRESP,
            input  [SLAVE_NUM-1:0]            S_AXI_BVALID,
            input  [SLAVE_NUM-1:0]            S_AXI_ARREADY,
            input  [SLAVE_NUM*DATA_WIDTH-1:0] S_AXI_RDATA,
            input  [SLAVE_NUM*2-1:0]          S_AXI_RRESP,
            input  [SLAVE_NUM-1:0]            S_AXI_RVALID,
            
           
           //Output from SLAVE to MASTER Routing Network (Output from AXI Interconnect) = Input to MASTER_AXI_INTERFACE
           output  [DATA_WIDTH-1:0] M_AXI_RDATA,
           output  M_AXI_RVALID,
           output  M_AXI_ARREADY,
           output  M_AXI_AWREADY,
           output  M_AXI_WREADY,
           output  M_AXI_BVALID,
           output  [1:0] M_AXI_BRESP,
           output [1:0] M_AXI_RRESP         
    );
        
        
        //ADDRESS DECODER to get SLAVE SELECT LINES 
        (* keep = "true", mark_debug = "true" *) wire [SLAVE_NUM-1:0] write_sel;
        (* keep = "true", mark_debug = "true" *) wire [SLAVE_NUM-1:0] read_sel;
        
        axi4_lite_addr_decoder #(
            .ADDR_WIDTH(ADDR_WIDTH),
            .SLAVE_NUM(SLAVE_NUM),
            .SLAVE_BASE_ADDR(SLAVE_BASE_ADDR),
            .SLAVE_ADDR_MASK(SLAVE_ADDR_MASK)
        ) write_decoder (
            .addr(M_AXI_AWADDR),
            .slave_sel(write_sel)
        );
        
        axi4_lite_addr_decoder #(
            .ADDR_WIDTH(ADDR_WIDTH),
            .SLAVE_NUM(SLAVE_NUM),
            .SLAVE_BASE_ADDR(SLAVE_BASE_ADDR),
            .SLAVE_ADDR_MASK(SLAVE_ADDR_MASK)
        ) read_decoder (
            .addr(M_AXI_ARADDR),
            .slave_sel(read_sel)
        );
    
        /////////////////////////////////////////////////////
    // Transaction Tracking
    /////////////////////////////////////////////////////
    
    (* keep = "true", mark_debug = "true" *) reg [SLAVE_NUM-1:0] write_sel_reg;
    (* keep = "true", mark_debug = "true" *) reg [SLAVE_NUM-1:0] read_sel_reg;
    
    (* keep = "true", mark_debug = "true" *) reg write_busy;
    (* keep = "true", mark_debug = "true" *) reg read_busy;
    
    always @(posedge clk) begin
        if(rst) begin
            write_sel_reg <= 0;
            write_busy <= 0;
        end
        else begin
    
            if(M_AXI_AWVALID && M_AXI_AWREADY) begin
                write_sel_reg <= write_sel;
                write_busy <= 1;
            end
    
            if(M_AXI_BVALID && M_AXI_BREADY)
                write_busy <= 0;
    
        end
    end
    
    always @(posedge clk) begin
        if(rst) begin
            read_sel_reg <= 0;
            read_busy <= 0;
        end
        else begin
    
            if(M_AXI_ARVALID && M_AXI_ARREADY) begin
                read_sel_reg <= read_sel;
                read_busy <= 1;
            end
    
            if(M_AXI_RVALID && M_AXI_RREADY)
                read_busy <= 0;
    
        end
    end
        
     /////////////////////////////////////////////////////
    // Master Ready Signals
    /////////////////////////////////////////////////////
    
    assign M_AXI_AWREADY = |(S_AXI_AWREADY & write_sel);
    //assign M_AXI_WREADY  = |(S_AXI_WREADY  & write_sel_reg);
    assign M_AXI_WREADY  = |(S_AXI_WREADY  & (write_sel | write_sel_reg));
    assign M_AXI_ARREADY = |(S_AXI_ARREADY & read_sel);
    
    
     /////////////////////////////////////////////////////
    // Master ? Slave Routing
    /////////////////////////////////////////////////////
    
    genvar i;
    
    generate
    for(i=0;i<SLAVE_NUM;i=i+1) begin : slave_connect
        
        assign S_AXI_AWADDR[i*ADDR_WIDTH +: ADDR_WIDTH] =
               M_AXI_AWADDR - SLAVE_BASE_ADDR[i*ADDR_WIDTH +: ADDR_WIDTH];
        
        assign S_AXI_AWVALID[i] = M_AXI_AWVALID & write_sel[i];
        
        assign S_AXI_WDATA[i*DATA_WIDTH +: DATA_WIDTH] = M_AXI_WDATA;
        
        assign S_AXI_WSTRB[i*4 +: 4] = M_AXI_WSTRB;
        
        assign S_AXI_WVALID[i] = M_AXI_WVALID & (write_sel[i] | write_sel_reg[i]);
        
        assign S_AXI_BREADY[i] = M_AXI_BREADY & write_sel_reg[i];
        
        assign S_AXI_ARADDR[i*ADDR_WIDTH +: ADDR_WIDTH] =
               M_AXI_ARADDR - SLAVE_BASE_ADDR[i*ADDR_WIDTH +: ADDR_WIDTH];
        
        assign S_AXI_ARVALID[i] = M_AXI_ARVALID & read_sel[i];
        
        assign S_AXI_RREADY[i] = M_AXI_RREADY & read_sel_reg[i];
        
        end
    endgenerate
    
        
    /////////////////////////////////////////////////////
    // Slave ? Master Routing
    /////////////////////////////////////////////////////
    
    (* keep = "true", mark_debug = "true" *) wire [SLAVE_NUM-1:0] bvalid_vec;
    (* keep = "true", mark_debug = "true" *) wire [SLAVE_NUM-1:0] rvalid_vec;
    
    assign bvalid_vec = S_AXI_BVALID & write_sel_reg;
    assign rvalid_vec = S_AXI_RVALID & read_sel_reg;
    
    assign M_AXI_BVALID = |bvalid_vec;
    assign M_AXI_RVALID = |rvalid_vec;
    
    /////////////////////////////////////////////////////
    // BRESP MUX
    /////////////////////////////////////////////////////
    
    reg [1:0] bresp_tmp;
    integer j;
    
    always @(*) begin
        bresp_tmp = 2'b00;
        for(j=0;j<SLAVE_NUM;j=j+1)
            if(write_sel_reg[j])
                bresp_tmp = S_AXI_BRESP[j*2 +: 2];
    end
    
    assign M_AXI_BRESP = bresp_tmp;
    
    
    /////////////////////////////////////////////////////
    // RDATA MUX
    /////////////////////////////////////////////////////
    
    reg [DATA_WIDTH-1:0] rdata_tmp;
    integer k;
    
    always @(*) begin
        rdata_tmp = 0;
        for(k=0;k<SLAVE_NUM;k=k+1)
            if(read_sel_reg[k])
                rdata_tmp = S_AXI_RDATA[k*DATA_WIDTH +: DATA_WIDTH];
    end
    
    assign M_AXI_RDATA = rdata_tmp;
    
    /////////////////////////////////////////////////////
    // RRESP MUX
    /////////////////////////////////////////////////////
    
    reg [1:0] rresp_tmp;
    integer m;
    
    always @(*) begin
        rresp_tmp = 2'b00;
        for(m=0;m<SLAVE_NUM;m=m+1)
            if(read_sel_reg[m])
                rresp_tmp = S_AXI_RRESP[m*2 +: 2];
    end
    
    assign M_AXI_RRESP = rresp_tmp;
    
endmodule

