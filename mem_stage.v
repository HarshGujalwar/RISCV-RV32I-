`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 24.03.2026 23:06:12
// Design Name: 
// Module Name: mem_stage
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
`include "decode.vh"

module mem_stage(
    input clk,
    input rst,
    
    // Inputs from Execute Stage
    input [31:0] result,
    input [31:0] op2_data,
    input mem_write,
    input mem_read,
    input [1:0] store_type,
    input [2:0] load_type,
    
    // Outputs to Writeback Stage
    (* keep = "true", mark_debug = "true" *) output reg [31:0] read_data,
     output wire [31:0] calculated_result,
    (* keep = "true", mark_debug = "true" *) output wire stall_axi,
    //output wire mem_read_data_valid,

    // IO to AXI4 Lite (Now registered where appropriate)
    (* keep = "true", mark_debug = "true" *) output         axi_write_start,
     output  [31:0] axi_write_addr,
    (* keep = "true", mark_debug = "true" *) output  [31:0] axi_write_data,
    (* keep = "true", mark_debug = "true" *) output  [3:0]  axi_write_strobe,
    input             axi_write_busy,
    
    (* keep = "true", mark_debug = "true" *) output        axi_read_start,
     output [31:0] axi_read_addr,
    input [31:0]      axi_read_data,
    input             axi_read_busy
);
    
        // Check if we have read/write instruction
    wire load_store_inst;
    assign load_store_inst = mem_write || mem_read;

    // Byte offset from address
    wire [1:0] byte_offset;
    assign byte_offset = result[1:0];

    // Generate byte strobe for axi4lite write channel
    reg [3:0] write_byte_strobe;

    // Combinational block to convert store type and byte offset to byte enables
    always @(*) begin
        case (store_type)
            `STORE_SB: begin
                if (byte_offset == 2'b00) write_byte_strobe = 4'b0001;
                if (byte_offset == 2'b01) write_byte_strobe = 4'b0010;
                if (byte_offset == 2'b10) write_byte_strobe = 4'b0100;
                if (byte_offset == 2'b11) write_byte_strobe = 4'b1000;
            end
            `STORE_SH: begin
                write_byte_strobe = !byte_offset[1] ? 4'b0011 : 4'b1100;
            end 
            `STORE_SW: begin
                write_byte_strobe = 4'b1111;
            end
            default: begin
                write_byte_strobe = 4'b0000;
            end
        endcase
    end
    
        // 1. Detect the falling edge of the AXI busy signals to know when a transaction finishes
    reg axi_was_busy;
    always @(posedge clk) begin
        if (rst) 
            axi_was_busy <= 1'b0;
        else 
            axi_was_busy <= axi_write_busy || axi_read_busy;
    end
    
    // Pulse high for 1 cycle when AXI finishes
    wire axi_done_pulse = axi_was_busy && !(axi_write_busy || axi_read_busy);
    
    assign stall_axi = load_store_inst && !axi_done_pulse;
    
    assign axi_read_start  = mem_read  && !axi_read_busy && !axi_done_pulse;
    assign axi_write_start = mem_write && !axi_write_busy && !axi_done_pulse;
    
    // 2. Track whether the current instruction has finished its memory operation
//    reg mem_op_completed;
//    always @(posedge clk) begin
//        if (rst) begin
//            mem_op_completed <= 1'b0;
//        end else if (axi_done_pulse) begin
//            // The AXI bus finished the job for this instruction
//            mem_op_completed <= 1'b1;
//        end else if (!stall_axi) begin
//            // Reset the completion flag when the pipeline advances to a NEW instruction
//            mem_op_completed <= 1'b0;
//        end
//    end
    
    // 3. Update your stall logic
    // Stall IF it's a memory instruction AND we haven't finished the operation yet
//    assign stall_axi = load_store_inst && !mem_op_completed;
    
    // 4. Update your start signals so they only pulse once
    // Only assert start if it's a memory op, it's not currently busy, AND we haven't already completed it
//    assign axi_write_start = mem_write && !axi_write_busy && !mem_op_completed;
//    assign axi_read_start  = mem_read  && !axi_read_busy  && !mem_op_completed;
    // Stall signals from axi
   // assign stall_axi = axi_write_busy || axi_read_busy; 

//    assign axi_write_start = mem_write;
    assign axi_write_addr = result;
    assign axi_write_data = op2_data;
    assign axi_write_strobe = write_byte_strobe;
    //assign axi_write_start = mem_write && !axi_write_busy;
   // assign axi_read_start  = mem_read  && !axi_read_busy;
    assign axi_read_addr = result;
    

    // Perform byte/half-word selection and sign/zero extension *after* the read.
    always @(*) begin
        case (load_type)
            `LOAD_LB: begin // LB - load byte, sign extend
                case (byte_offset)
                    2'b00: read_data = {{24{axi_read_data[7]}},  axi_read_data[7:0]};
                    2'b01: read_data = {{24{axi_read_data[15]}}, axi_read_data[15:8]};
                    2'b10: read_data = {{24{axi_read_data[23]}}, axi_read_data[23:16]};
                    2'b11: read_data = {{24{axi_read_data[31]}}, axi_read_data[31:24]};
                    default: read_data = 32'h00000000;
                endcase
            end
            `LOAD_LH: begin // LH - load halfword, sign extend
                if (byte_offset[1] == 1'b0) read_data = {{16{axi_read_data[15]}}, axi_read_data[15:0]};
                else                        read_data = {{16{axi_read_data[31]}}, axi_read_data[31:16]};
            end
            `LOAD_LW: begin // LW - load word
                read_data = axi_read_data;
            end
            `LOAD_LBU: begin // LBU - load byte, zero extend
                case (byte_offset)
                    2'b00: read_data = {24'h0, axi_read_data[7:0]};
                    2'b01: read_data = {24'h0, axi_read_data[15:8]};
                    2'b10: read_data = {24'h0, axi_read_data[23:16]};
                    2'b11: read_data = {24'h0, axi_read_data[31:24]};
                    default: read_data = 32'h00000000;
                endcase
            end
            `LOAD_LHU: begin // LHU - load halfword, zero extend
                if (byte_offset[1] == 1'b0) read_data = {16'h0, axi_read_data[15:0]};
                else                        read_data = {16'h0, axi_read_data[31:16]};
            end
            default: read_data = axi_read_data;
        endcase
    end

    assign calculated_result = result;
    // Internal wire for byte offset
//    wire [1:0] byte_offset = result[1:0];
    
//    reg flag;

//    // Stall logic: if either AXI channel is busy, we stall the whole stage
//    assign stall_axi = axi_write_busy || axi_read_busy;

//    // --- AXI Output Registration (EX -> MEM Boundary) ---
//    always @(posedge clk) begin
//        if (rst) begin
//            axi_write_start  <= 1'b0;
//            axi_read_start   <= 1'b0;
//            axi_write_addr   <= 32'h0;
//            axi_write_data   <= 32'h0;
//            axi_write_strobe <= 4'b0000;
//            axi_read_addr    <= 32'h0;
//            calculated_result <= 32'h0;
            
//        end else if (!stall_axi) begin
//            // We only update memory requests if we aren't currently waiting on one
//            axi_write_start <= mem_write;
//            axi_read_start  <= mem_read;
//            axi_write_addr  <= result;
//            axi_read_addr   <= result;
//            calculated_result <= result; // Passed to WB stage for non-load instructions

//            // Handle Data Alignment for Stores
//            case (store_type)
//                `STORE_SB: begin
//                    axi_write_strobe <= (4'b0001 << byte_offset);
//                    axi_write_data   <= {4{op2_data[7:0]}}; // Replicate byte across lanes
//                end
//                `STORE_SH: begin
//                    axi_write_strobe <= byte_offset[1] ? 4'b1100 : 4'b0011;
//                    axi_write_data   <= {2{op2_data[15:0]}}; // Replicate halfword
//                end
//                `STORE_SW: begin
//                    axi_write_strobe <= 4'b1111;
//                    axi_write_data   <= op2_data;
//                end
//                default: begin
//                    axi_write_strobe <= 4'b0000;
//                    axi_write_data   <= 32'h0;
//                end
//            endcase
//        end
//    end

////     --- Load Data Processing (Combinational) ---
////     This processes the data returning from the AXI bus.
////     Usually, this is captured by the Writeback stage register.
//    always @(*) begin
//        case (load_type)
//            `LOAD_LB: begin 
//                case (byte_offset)
//                    2'b00:   read_data = {{24{axi_read_data[7]}},  axi_read_data[7:0]};
//                    2'b01:   read_data = {{24{axi_read_data[15]}}, axi_read_data[15:8]};
//                    2'b10:   read_data = {{24{axi_read_data[23]}}, axi_read_data[23:16]};
//                    2'b11:   read_data = {{24{axi_read_data[31]}}, axi_read_data[31:24]};
//                    default: read_data = 32'h0;
//                endcase
//            end
//            `LOAD_LH: begin 
//                read_data = byte_offset[1] ? {{16{axi_read_data[31]}}, axi_read_data[31:16]} : 
//                                             {{16{axi_read_data[15]}}, axi_read_data[15:0]};
//            end
//            `LOAD_LW:  read_data = axi_read_data;
//            `LOAD_LBU: begin 
//                case (byte_offset)
//                    2'b00:   read_data = {24'h0, axi_read_data[7:0]};
//                    2'b01:   read_data = {24'h0, axi_read_data[15:8]};
//                    2'b10:   read_data = {24'h0, axi_read_data[23:16]};
//                    2'b11:   read_data = {24'h0, axi_read_data[31:24]};
//                    default: read_data = 32'h0;
//                endcase
//            end
//            `LOAD_LHU: begin 
//                read_data = byte_offset[1] ? {16'h0, axi_read_data[31:16]} : 
//                                             {16'h0, axi_read_data[15:0]};
//            end
//            default: read_data = axi_read_data;
//        endcase
//    end

//    always @(posedge clk) begin
//        if (rst) begin
//            read_data <= 32'h0;
//        end 
//        else if (!axi_read_busy) begin
//            // Whenever AXI is done, capture and HOLD the value
//            case (load_type)
//                `LOAD_LW:  read_data <= axi_read_data;
//                `LOAD_LB:  read_data <= {{24{axi_read_data[7]}}, axi_read_data[7:0]};
//                `LOAD_LH:  read_data <= {{16{axi_read_data[15]}}, axi_read_data[15:0]};
//                `LOAD_LBU: read_data <= {24'h0, axi_read_data[7:0]};
//                `LOAD_LHU: read_data <= {16'h0, axi_read_data[15:0]};
//                default:   read_data <= axi_read_data;
//            endcase
//        end
//    end








// ----------------------------------------
// Detect AXI read completion
// ----------------------------------------




//reg axi_read_busy_d;

//always @(posedge clk) begin
//    if (rst)
//        axi_read_busy_d <= 1'b0;
//    else
//        axi_read_busy_d <= axi_read_busy;
//end

//// 1-cycle pulse when read completes
//wire read_data_valid = axi_read_busy_d && !axi_read_busy;

////reg read_data_valid_r;      //ADDED
    
////always @(posedge clk) begin             //ADDED
////    if (rst)
////        read_data_valid_r <= 1'b0;
////    else
////        read_data_valid_r <= read_data_valid;
////end
//// ----------------------------------------
//// Capture read data (REGISTERED)
//// ----------------------------------------
//always @(posedge clk) begin
//    if (rst) begin
//        read_data <= 32'h0;
//    end 
//    else if (read_data_valid) begin
//        case (load_type)
//            `LOAD_LB: begin 
//                case (result[1:0])
//                    2'b00: read_data <= {{24{axi_read_data[7]}},  axi_read_data[7:0]};
//                    2'b01: read_data <= {{24{axi_read_data[15]}}, axi_read_data[15:8]};
//                    2'b10: read_data <= {{24{axi_read_data[23]}}, axi_read_data[23:16]};
//                    2'b11: read_data <= {{24{axi_read_data[31]}}, axi_read_data[31:24]};
//                endcase
//            end

//            `LOAD_LH: begin
//                read_data <= result[1] ?
//                    {{16{axi_read_data[31]}}, axi_read_data[31:16]} :
//                    {{16{axi_read_data[15]}}, axi_read_data[15:0]};
//            end

//            `LOAD_LW: begin
//                read_data <= axi_read_data;
//            end

//            `LOAD_LBU: begin 
//                case (result[1:0])
//                    2'b00: read_data <= {24'h0, axi_read_data[7:0]};
//                    2'b01: read_data <= {24'h0, axi_read_data[15:8]};
//                    2'b10: read_data <= {24'h0, axi_read_data[23:16]};
//                    2'b11: read_data <= {24'h0, axi_read_data[31:24]};
//                endcase
//            end

//            `LOAD_LHU: begin
//                read_data <= result[1] ?
//                    {16'h0, axi_read_data[31:16]} :
//                    {16'h0, axi_read_data[15:0]};
//            end

//            default: begin
//                read_data <= axi_read_data;
//            end
//        endcase
//    end
//end

//assign mem_read_data_valid = read_data_valid; //ADDED

endmodule