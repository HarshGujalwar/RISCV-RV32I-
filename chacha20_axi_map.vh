`ifndef CHACHA20_AXI_MAP_VH
`define CHACHA20_AXI_MAP_VH
    
    // ==========================================================
    // ChaCha20 Cryptographic Accelerator Memory Map
    // ==========================================================
    
    // Base Address (Matches CHACHA20_BASE_ADDR in C and AXI Interconnect)
    `define CHACHA20_BASE_ADDR      32'h4000_0000
    
    // ----------------------------------------------------------
    // BYTE OFFSETS 
    // ----------------------------------------------------------
    `define CHACHA_BYTE_KEY_START   8'h00
    `define CHACHA_BYTE_KEY_END     8'h1C
    `define CHACHA_BYTE_NONCE_START 8'h20
    `define CHACHA_BYTE_NONCE_END   8'h28
    `define CHACHA_BYTE_COUNTER     8'h2C
    `define CHACHA_BYTE_CONTROL     8'h30
    `define CHACHA_BYTE_STATUS      8'h34
    
    // 0x38 - 0x3C is Padding/Reserved
    `define CHACHA_BYTE_DIN_START   8'h40
    `define CHACHA_BYTE_DIN_END     8'h7C
    `define CHACHA_BYTE_DOUT_START  8'h80
    `define CHACHA_BYTE_DOUT_END    8'hBC
    
    // ----------------------------------------------------------
    // WORD OFFSETS (Byte Offset >> 2)
    // (Highly recommended for Verilog case statements & array indexing)
    // ----------------------------------------------------------
    `define CHACHA_WORD_KEY_START   8'h00  // 0x00 / 4
    `define CHACHA_WORD_KEY_END     8'h07  // 0x1C / 4
    `define CHACHA_WORD_NONCE_START 8'h08  // 0x20 / 4
    `define CHACHA_WORD_NONCE_END   8'h0A  // 0x28 / 4
    `define CHACHA_WORD_COUNTER     8'h0B  // 0x2C / 4
    `define CHACHA_WORD_CONTROL     8'h0C  // 0x30 / 4
    `define CHACHA_WORD_STATUS      8'h0D  // 0x34 / 4
    `define CHACHA_WORD_DIN_START   8'h10  // 0x40 / 4
    `define CHACHA_WORD_DIN_END     8'h1F  // 0x7C / 4
    `define CHACHA_WORD_DOUT_START  8'h20  // 0x80 / 4
    `define CHACHA_WORD_DOUT_END    8'h2F  // 0xBC / 4
    
    // ----------------------------------------------------------
    // REGISTER BIT MASKS & INDEXES
    // ----------------------------------------------------------
    
    // Control Register (0x30)
    `define CHACHA_CTRL_START_BIT   0
    `define CHACHA_CTRL_START_MASK  32'h0000_0001
    
    // Status Register (0x34)
    `define CHACHA_STAT_BUSY_BIT    0
    `define CHACHA_STAT_DONE_BIT    1
    `define CHACHA_STAT_BUSY_MASK   32'h0000_0001
    `define CHACHA_STAT_DONE_MASK   32'h0000_0002

`endif // CHACHA20_AXI_MAP_VH