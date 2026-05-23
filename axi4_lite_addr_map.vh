`ifndef AXI4_LITE_ADDR_MAP_VH
`define AXI4_LITE_ADDR_MAP_VH

// ==========================================================
// AXI4-Lite Interconnect Configuration
// ==========================================================

`define SLAVE_NUM  5

`define ADDR_WIDTH 32
`define DATA_WIDTH 32

// ==========================================================
// Address Map Definition
// ==========================================================
// Order in concatenation: {S4, S3, S2, S1, S0}
//
// S0 -> Data Memory
// S1 -> GPIO
// S2 -> UART
// S3 -> ChaCha20
// S4 -> Timer

// ----------------------------------------------------------
// Base Addresses (aligned to 256B)
// ----------------------------------------------------------

`define SLAVE_BASE_ADDR_MAP { \
    32'h5000_0000,  /* S4: TIMER */ \
    32'h4000_0000,  /* S3: CHACHA20 */ \
    32'h3000_0000,  /* S2: UART */ \
    32'h2000_0000,  /* S1: GPIO */ \
    32'h0000_1000   /* S0: DATA MEMORY */ \
}

// ----------------------------------------------------------
// Address Masks
// Each slave gets 256 Bytes
// ----------------------------------------------------------

`define SLAVE_ADDR_MASK_MAP { \
    32'hFFFF_FF00, \
    32'hFFFF_FF00, \
    32'hFFFF_FF00, \
    32'hFFFF_FF00, \
    32'hFFFF_FF00  \
}

`endif

