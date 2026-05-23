//`ifndef M_DEFINITIONS_VH
//`define M_DEFINITIONS_VH

////////////////////////////////////////////
//// FUNC3 VALUES (needed)
////////////////////////////////////////////

//`define FUNC3_MUL     3'b000
//`define FUNC3_MULH    3'b001
//`define FUNC3_MULHSU  3'b010
//`define FUNC3_MULHU   3'b011
//`define FUNC3_DIV     3'b100
//`define FUNC3_DIVU    3'b101
//`define FUNC3_REM     3'b110
//`define FUNC3_REMU    3'b111

////////////////////////////////////////////
//// OPCODE + FUNC7 (needed)
////////////////////////////////////////////

//`define OPCODE_ALU_M  7'b0110011
//`define FUNC7_M       7'b0000001

//`endif

`ifndef M_DEFINITIONS_V
`define M_DEFINITIONS_V

// Definitions of M operations
`define MUL    3'b000 // multiplication returning 32 lower bits
`define MULH   3'b001 // multiplication (signed x signed) sending 32 upper bits
`define MULHSU 3'b010 // multiplication (signed x unsigned) sending 32 upper bits
`define MULHU  3'b011 // multiplication (unsigned x unsigned) sending 32 upper bits
`define DIV    3'b100 // signed division
`define DIVU   3'b101 // unsigned division
`define REM    3'b110 // remainder of signed division
`define REMU   3'b111 // remainder of unsigned division

// Other fields defining the usage of M extension
`define OPCODE 7'b0110011 // ALU operation
`define FUNC7  7'b0000001 // M extension

// Macros to extract important parts from instruction and detect ops
`define GET_IR_OPCODE(ir) (ir[6:0])
`define GET_IR_FUNC3(ir)  (ir[14:12])
`define GET_IR_FUNC7(ir)  (ir[31:25])
`define IS_MULT(f3)       (f3[2] == 1'b0)
`define IS_DIV(f3)        (f3[2] == 1'b1 && f3[1] == 1'b0)
`define IS_REM(f3)        (f3[2] == 1'b1 && f3[1] == 1'b1)
`define IS_NEGATIVE(val)  (val[31])

//// CONTROL SIGNALS

// Multiplexer for R register
`define MUX_R_LENGTH 3
`define MUX_R_KEEP       3'd0 //R=R
`define MUX_R_A          3'd1 //R = rs1
`define MUX_R_A_NEG      3'd2 //R = -rs1
`define MUX_R_SUB_KEEP   3'd3 // if negative -> keep else subtract
`define MUX_R_MULT_LOWER 3'd4 // R = lower 32 bits of product

// Multiplexer for Divisor D register
`define MUX_D_LENGTH 2
`define MUX_D_KEEP  2'd0  // no change
`define MUX_D_B     2'd1  // load rs2
`define MUX_D_B_NEG 2'd2  // load -rs2
`define MUX_D_SHR   2'd3  // D>>1

// Multiplexer for (Quotient) Z register
`define MUX_Z_LENGTH 2
`define MUX_Z_KEEP       2'd0  //  no change
`define MUX_Z_ZERO       2'd1  //  Z = 0
`define MUX_Z_SHL_ADD    2'd2  //  Z << 1 + bit
`define MUX_Z_MULT_UPPER 2'd3  //  upper 32 bits

// Multiplexer for multA input
`define MUX_MULTA_LENGTH 2
`define MUX_MULTA_R_UNSIGNED 2'd0
`define MUX_MULTA_R_SIGNED   2'd1
`define MUX_MULTA_ZERO       2'd2

// Multiplexer for multB input
`define MUX_MULTB_LENGTH 2
`define MUX_MULTB_D_UNSIGNED 2'd0
`define MUX_MULTB_D_SIGNED   2'd1
`define MUX_MULTB_ZERO       2'd2

// Multiplexer for output inverter
`define MUX_DIV_REM_LENGTH 1
`define MUX_DIV_REM_R 1'd0 // select R (remainder)
`define MUX_DIV_REM_Z 1'd1 // select Z (quotient)

// Multiplexer for output
`define MUX_OUT_LENGTH 3
`define MUX_OUT_ZERO         3'd0  // 0
`define MUX_OUT_DIV_REM      3'd1  // result
`define MUX_OUT_DIV_REM_NEG  3'd2  // -result
`define MUX_OUT_MULT_LOWER   3'd3  // lower 32 bits
`define MUX_OUT_MULT_UPPER   3'd4  // upper 32 bits
`define MUX_OUT_ALL1         3'd5  // 0XFFFFFFFF
`define MUX_OUT_MINUS_1      3'd6  // -1

`endif // M_DEFINITIONS_V
