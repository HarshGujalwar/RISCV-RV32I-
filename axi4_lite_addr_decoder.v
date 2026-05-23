`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 30.03.2026 19:29:27
// Design Name: 
// Module Name: axi4_lite_addr_decoder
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

module axi4_lite_addr_decoder #(
    parameter ADDR_WIDTH = 32,
    parameter SLAVE_NUM  = 5,

    // Flattened parameters (each slave uses ADDR_WIDTH bits)
    parameter [SLAVE_NUM*ADDR_WIDTH-1:0] SLAVE_BASE_ADDR = 0,
    parameter [SLAVE_NUM*ADDR_WIDTH-1:0] SLAVE_ADDR_MASK = 0
)(
    input  [ADDR_WIDTH-1:0] addr,
    output reg [SLAVE_NUM-1:0] slave_sel
);

    integer i;
    
    reg [ADDR_WIDTH-1:0] base_addr;
    reg [ADDR_WIDTH-1:0] addr_mask;
    
    always @(*) begin
        slave_sel = {SLAVE_NUM{1'b0}};
    
        for (i = 0; i < SLAVE_NUM; i = i + 1) begin
                base_addr = SLAVE_BASE_ADDR[i*ADDR_WIDTH +: ADDR_WIDTH];
                addr_mask = SLAVE_ADDR_MASK[i*ADDR_WIDTH +: ADDR_WIDTH];
    
                if ((addr & addr_mask) == base_addr)
                    slave_sel[i] = 1'b1;
        end
    end

endmodule
