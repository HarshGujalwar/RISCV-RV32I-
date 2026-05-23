`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 18.03.2026 11:11:44
// Design Name: 
// Module Name: chacha20_core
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


module chacha20_core(
    input  wire        clk,
    input  wire        rst,
    
    // Control
    input  wire        start_trigger,
    output reg         status_busy,
    output reg         status_done,
    
    // Data Inputs (Flattened arrays )
    input  wire [255:0] key_in_flat,    // 8x32 bits
    input  wire [95:0]  nonce_in_flat,  // 3x32 bits
    input  wire [31:0]  counter_in,
    input  wire [511:0] data_in_flat,   // 16x32 bits
    
    // Data Output
    output reg  [511:0] data_out_flat   // 16x32 bits

    );
    
    reg [31:0] state [0:15];
    reg [31:0] initial_state [0:15];
    reg [4:0]  round_count;     
    
    localparam S_IDLE      = 3'd0;
    localparam S_LOAD      = 3'd1;
    localparam S_COMPUTE   = 3'd2;
    localparam S_ADD_STATE = 3'd3;
    localparam S_XOR_DATA  = 3'd4;
    localparam S_DONE      = 3'd5;
    
    reg [2:0] current_state;

    // --- Quarter Round Instantiations ---
    wire [31:0] qr_a_in [0:3], qr_b_in [0:3], qr_c_in [0:3], qr_d_in [0:3];
    wire [31:0] qr_a_out[0:3], qr_b_out[0:3], qr_c_out[0:3], qr_d_out[0:3];
    
    genvar g;
    generate
        for (g = 0; g < 4; g = g + 1) begin : qr_blocks
            quarter_round_function qr (
                .a_in(qr_a_in[g]), .b_in(qr_b_in[g]), .c_in(qr_c_in[g]), .d_in(qr_d_in[g]),
                .a_out(qr_a_out[g]), .b_out(qr_b_out[g]), .c_out(qr_c_out[g]), .d_out(qr_d_out[g])
            );
        end
    endgenerate

    // --- Multiplexing Logic (Even = Columns, Odd = Diagonals) ---
    wire is_odd_round = round_count[0];     

    // QR 0 (Col 0 or Diag 0)
    assign qr_a_in[0] = state[0];
    assign qr_b_in[0] = is_odd_round ? state[5]  : state[4];
    assign qr_c_in[0] = is_odd_round ? state[10] : state[8];
    assign qr_d_in[0] = is_odd_round ? state[15] : state[12];

    // QR 1 (Col 1 or Diag 1)
    assign qr_a_in[1] = state[1];
    assign qr_b_in[1] = is_odd_round ? state[6]  : state[5];
    assign qr_c_in[1] = is_odd_round ? state[11] : state[9];
    assign qr_d_in[1] = is_odd_round ? state[12] : state[13];

    // QR 2 (Col 2 or Diag 2)
    assign qr_a_in[2] = state[2];
    assign qr_b_in[2] = is_odd_round ? state[7]  : state[6];
    assign qr_c_in[2] = is_odd_round ? state[8]  : state[10];
    assign qr_d_in[2] = is_odd_round ? state[13] : state[14];

    // QR 3 (Col 3 or Diag 3)
    assign qr_a_in[3] = state[3];
    assign qr_b_in[3] = is_odd_round ? state[4]  : state[7];
    assign qr_c_in[3] = is_odd_round ? state[9]  : state[11];
    assign qr_d_in[3] = is_odd_round ? state[14] : state[15];

    integer i;

    // --- Core State Machine ---
    always @(posedge clk) begin
    
        if (rst) begin
        
            current_state <= S_IDLE;
            status_busy   <= 1'b0;
            status_done   <= 1'b0;
            round_count   <= 5'd0;
            
        end else begin
        
            case (current_state)
                S_IDLE: begin
                    
                    if (start_trigger) begin
                        status_done   <= 1'b0;
                        current_state <= S_LOAD;
                        status_busy   <= 1'b1;
                    end
                end

                S_LOAD: begin
                                // Row 0: Constants
                                state[0] <= 32'h61707865; state[1] <= 32'h3320646e; 
                                state[2] <= 32'h79622d32; state[3] <= 32'h6b206574;
                                
                                // Row 1 & 2: Key
                                for (i=0; i<8; i=i+1) 
                                
                                    state[4+i] <= key_in_flat[i*32 +: 32];
                                    
                                    
                                // Row 3: Counter and Nonce
                                state[12] <= counter_in;
                                for (i=0; i<3; i=i+1) 
                                    state[13+i] <= nonce_in_flat[i*32 +: 32];
                                
                                // Save initial state for the final addition
                                initial_state[0] <= 32'h61707865; initial_state[1] <= 32'h3320646e; 
                                initial_state[2] <= 32'h79622d32; initial_state[3] <= 32'h6b206574;
                                
                                for (i=0; i<8; i=i+1) 
                                    initial_state[4+i] <= key_in_flat[i*32 +: 32];
                                
                                initial_state[12] <= counter_in;
                                
                                for (i=0; i<3; i=i+1)
                                    initial_state[13+i] <= nonce_in_flat[i*32 +: 32];
            
                                round_count <= 5'd0;
                                
                                current_state <= S_COMPUTE;
                           end

                S_COMPUTE: begin
                    // Write back the results from the combinational QR blocks
                                state[0] <= qr_a_out[0]; 
                                state[1] <= qr_a_out[1]; 
                                state[2] <= qr_a_out[2]; 
                                state[3] <= qr_a_out[3];
                    
                                if (is_odd_round) begin // Diagonals
                                    state[5] <= qr_b_out[0]; state[10]<= qr_c_out[0]; state[15]<= qr_d_out[0];
                                    state[6] <= qr_b_out[1]; state[11]<= qr_c_out[1]; state[12]<= qr_d_out[1];
                                    state[7] <= qr_b_out[2]; state[8] <= qr_c_out[2]; state[13]<= qr_d_out[2];
                                    state[4] <= qr_b_out[3]; state[9] <= qr_c_out[3]; state[14]<= qr_d_out[3];
                                end else begin // Columns
                                    state[4] <= qr_b_out[0]; state[8] <= qr_c_out[0]; state[12]<= qr_d_out[0];
                                    state[5] <= qr_b_out[1]; state[9] <= qr_c_out[1]; state[13]<= qr_d_out[1];
                                    state[6] <= qr_b_out[2]; state[10]<= qr_c_out[2]; state[14]<= qr_d_out[2];
                                    state[7] <= qr_b_out[3]; state[11]<= qr_c_out[3]; state[15]<= qr_d_out[3];
                                end

                                if (round_count == 5'd19)   
                                    current_state <= S_ADD_STATE;
                                else 
                                    round_count <= round_count + 1;
                            end

                S_ADD_STATE: begin
                                for (i=0; i<16; i=i+1) 
                                    state[i] <= state[i] + initial_state[i];
                                    
                                current_state <= S_XOR_DATA;
                            end

                S_XOR_DATA: begin
                                for (i=0; i<16; i=i+1) 
                                    data_out_flat[i*32 +: 32] <= data_in_flat[i*32 +: 32] ^ state[i];
                                    
                                current_state <= S_DONE;
                            end

                S_DONE: begin
                            status_busy <= 1'b0;
                            status_done <= 1'b1;
                            current_state <= S_IDLE;
                        end
            endcase
        end
    end
endmodule
