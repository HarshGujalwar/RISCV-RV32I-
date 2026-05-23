`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.03.2026 21:15:02
// Design Name: 
// Module Name: m_controller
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
`include "m_definitions.vh"

module m_controller(
    // CONTROL INPUTS
    input  wire clk, resetn,
    input  wire pcpi_valid,
    // DATA INPUTS
    input  wire [31:0] instruction,
    input  wire [31:0] rs1, rs2,
    // CONTROL OUTPUTS
    (* keep = "true", mark_debug = "true" *) output reg  [`MUX_R_LENGTH-1:0] mux_R,
    (* keep = "true", mark_debug = "true" *) output reg  [`MUX_D_LENGTH-1:0] mux_D,
    (* keep = "true", mark_debug = "true" *) output reg  [`MUX_Z_LENGTH-1:0] mux_Z,
    (* keep = "true", mark_debug = "true" *) output reg  [`MUX_MULTA_LENGTH-1:0] mux_multA,
    (* keep = "true", mark_debug = "true" *) output reg  [`MUX_MULTB_LENGTH-1:0] mux_multB,
    (* keep = "true", mark_debug = "true" *) output reg  [`MUX_DIV_REM_LENGTH-1:0] mux_div_rem,
    (* keep = "true", mark_debug = "true" *) output reg  [`MUX_OUT_LENGTH-1:0] mux_out,
    (* keep = "true", mark_debug = "true" *) output reg  pcpi_ready,
    (* keep = "true", mark_debug = "true" *) output reg  pcpi_wr,
    (* keep = "true", mark_debug = "true" *) output reg  pcpi_busy,
    // DATA OUTPUTS
    (* keep = "true", mark_debug = "true" *) output wire [31:0] rs1_neg, rs2_neg
);

reg [4:0] counter; 
reg [4:0] counter_next;
reg [2:0] current_func, next_current_func; 

localparam IDLE     = 3'b000;
localparam DIVID    = 3'b010;
localparam SELECT   = 3'b011;
localparam DONE     = 3'b100;
localparam PRE_MULT = 3'b101;
localparam MULTIP   = 3'b110;

reg [2:0] state, next_state;

assign rs1_neg = -rs1;
assign rs2_neg = -rs2;

// --- HELPER FUNCTIONS ---
function rs1_is_signed;
    input [2:0] cur_func3;
    begin
        rs1_is_signed = (cur_func3==`MULH || cur_func3==`MULHSU || cur_func3==`DIV || cur_func3==`REM);
    end
endfunction

function rs2_is_signed;
    input [2:0] cur_func3;
    begin
        rs2_is_signed = (cur_func3==`MULH || cur_func3==`DIV || cur_func3==`REM);
    end
endfunction

// --- SYNTHESIS FIX: CLEAN COMBINATIONAL WIRES ---
wire [2:0] active_func = (state == IDLE && pcpi_valid) ? `GET_IR_FUNC3(instruction) : current_func;

wire [31:0] abs_rs1 = (`IS_NEGATIVE(rs1) && rs1_is_signed(active_func)) ? rs1_neg : rs1;
wire [31:0] abs_rs2 = (`IS_NEGATIVE(rs2) && rs2_is_signed(active_func)) ? rs2_neg : rs2;

wire rs1_smaller_rs2 = (abs_rs1 < abs_rs2);

always @(posedge clk or negedge resetn) begin
    if(!resetn) begin
        state <= IDLE;
        counter <= 5'b00000;
        current_func <= 3'd0;
    end else begin
        state <= next_state;
        counter <= counter_next;
        current_func <= next_current_func;
    end
end

always @(*) begin
    // Default outputs
    mux_R = `MUX_R_KEEP;
    mux_D = `MUX_D_KEEP;
    mux_Z = `MUX_Z_KEEP;
    mux_multA = `MUX_MULTA_ZERO;
    mux_multB = `MUX_MULTB_ZERO;
    mux_div_rem = `MUX_DIV_REM_R;
    mux_out = `MUX_OUT_ZERO;
    pcpi_ready = 1'b0;
    pcpi_wr = 1'b0;
    pcpi_busy = 1'b0;
    next_current_func = current_func;
    counter_next = 5'd0;
    next_state = state;

    case (state)
        IDLE: begin
            mux_multA = `MUX_MULTA_ZERO;
            mux_multB = `MUX_MULTB_ZERO;
            counter_next = 5'd0;
            
            if (pcpi_valid && (`GET_IR_OPCODE(instruction) == `OPCODE) 
                           && (`GET_IR_FUNC7(instruction) == `FUNC7)) begin            
                
                next_current_func = `GET_IR_FUNC3(instruction);
                mux_Z = `MUX_Z_ZERO;
                
                // --- THE FINAL FIX: PERFECTED ROUTING ---
                if (`IS_DIV(next_current_func) || `IS_REM(next_current_func)) begin
                    if (rs2 == 32'd0 || rs1_smaller_rs2 || (rs1 == 32'hFFFFFFFF && rs2 == 32'hFFFFFFFF)) begin
                        mux_R = `MUX_R_A; // SHORTCUT: Load raw rs1 (Do not strip sign!)
                        mux_D = `MUX_D_B; // SHORTCUT: Load raw rs2
                        next_state = DONE;
                    end else begin
                        // STANDARD DIVISION: Safe to strip signs here because we are running the loop
                        mux_R = (`IS_NEGATIVE(rs1) && rs1_is_signed(next_current_func)) ? `MUX_R_A_NEG : `MUX_R_A;
                        mux_D = (`IS_NEGATIVE(rs2) && rs2_is_signed(next_current_func)) ? `MUX_D_B_NEG : `MUX_D_B;
                        next_state = DIVID;
                    end
                end else begin
                    // MULTIPLICATION: Always load raw inputs for the DSP slices
                    mux_R = `MUX_R_A; 
                    mux_D = `MUX_D_B; 
                    next_state = SELECT;
                end

            end else begin
                next_state = IDLE;
            end      
        end

        DIVID: begin
            pcpi_busy = 1'b1;
            mux_R = `MUX_R_SUB_KEEP;
            mux_D = `MUX_D_SHR;
            mux_Z = `MUX_Z_SHL_ADD;

            if (counter < 5'b11111) begin
                next_state = DIVID;
                counter_next = counter + 5'b00001;
            end else begin
                next_state = SELECT;
            end
        end

        SELECT, PRE_MULT, MULTIP: begin 
            pcpi_busy = 1'b1;

            if (`IS_MULT(current_func)) begin
                case(current_func)
                    `MULH: begin
                        mux_multA = `MUX_MULTA_R_SIGNED;
                        mux_multB = `MUX_MULTB_D_SIGNED;
                    end
                    `MULHSU: begin
                        mux_multA = `MUX_MULTA_R_SIGNED;
                        mux_multB = `MUX_MULTB_D_UNSIGNED;
                    end
                    default: begin
                        mux_multA = `MUX_MULTA_R_UNSIGNED;
                        mux_multB = `MUX_MULTB_D_UNSIGNED;
                    end
                endcase
            end

            if (state == SELECT) begin
                mux_div_rem = `IS_DIV(current_func) ? `MUX_DIV_REM_Z : `MUX_DIV_REM_R;
                next_state = `IS_MULT(current_func) ? PRE_MULT : DONE;
            end 
            else if (state == PRE_MULT) begin
                next_state = MULTIP;
            end 
            else if (state == MULTIP) begin
                if (current_func == `MUL) begin
                    mux_R = `MUX_R_MULT_LOWER;
                    mux_div_rem = `MUX_DIV_REM_R;
                end else begin
                    mux_Z = `MUX_Z_MULT_UPPER;
                    mux_div_rem = `MUX_DIV_REM_Z;
                end
                next_state = DONE;
            end
        end

        DONE: begin
            if (`IS_MULT(current_func)) begin
                mux_div_rem = (current_func == `MUL) ? `MUX_DIV_REM_R : `MUX_DIV_REM_Z;
                mux_out = `MUX_OUT_DIV_REM;
            end else begin
                mux_div_rem = `IS_DIV(current_func) ? `MUX_DIV_REM_Z : `MUX_DIV_REM_R;

                if (rs2 == 32'd0) begin                              
                    if(`IS_REM(current_func)) begin                  
                        mux_out = `MUX_OUT_DIV_REM;                 
                    end else if (current_func == `DIV) begin         
                        mux_out = `MUX_OUT_MINUS_1;                  
                    end else begin      
                        mux_out = `MUX_OUT_ALL1;                     
                    end
                end else if (rs1_smaller_rs2) begin                   
                    mux_out = `IS_DIV(current_func) ? `MUX_OUT_ZERO : `MUX_OUT_DIV_REM;
                end else if (rs1 == 32'hFFFFFFFF && rs2 == 32'hFFFFFFFF) begin  
                    mux_out = (current_func == `DIV) ? `MUX_OUT_DIV_REM : `MUX_OUT_ZERO;
                end else begin
                    // Loop ran. R and Z hold absolute values. Safely apply sign correction!
                    if ((current_func == `DIV && (`IS_NEGATIVE(rs1) != `IS_NEGATIVE(rs2)))
                            || (current_func == `REM && `IS_NEGATIVE(rs1))) begin 
                        mux_out = `MUX_OUT_DIV_REM_NEG;
                    end else begin
                        mux_out = `MUX_OUT_DIV_REM;
                    end
                end
            end

            pcpi_ready = 1'b1;
            pcpi_wr = 1'b1;
            pcpi_busy = 1'b0;

            next_state = IDLE;
        end

        default: next_state = IDLE;
    endcase
end

endmodule