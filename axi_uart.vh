`ifndef __AXI4L_UART_REGISTERS_VH__
`define __AXI4L_UART_REGISTERS_VH__

// ---------------------------------------------------------
// Core Memory Map Offsets
// ---------------------------------------------------------
`define _UART_RBR_                  3'd0  // RX Buffer (Read-Only)
`define _UART_THR_                  3'd0  // TX Buffer (Write-Only)
`define _UART_IER_                  3'd1  // Interrupt Enable
`define _UART_BAUD_DIVISOR_         3'd2  // Custom Baud Rate Divider
`define _UART_LCR_                  3'd3  // Line Control Reg
`define _UART_LSR_                  3'd5  // Line Status Reg

// ---------------------------------------------------------
// Line Control Register (LCR) Bit Allocations
// ---------------------------------------------------------
`define _UART_CONFIG_STOP_BITS_     2     // 0 = 1 stop bit, 1 = 2 stop bits
`define _UART_CONFIG_PARITY_EN_     3     // Parity generation/checking enable
`define _UART_CONFIG_PARITY_MODE_   4     // 0 = Odd parity, 1 = Even parity
`define _UART_CONFIG_DLAB_          7     // Divisor Latch Access Bit

// ---------------------------------------------------------
// Line Status Register (LSR) Bit Allocations
// ---------------------------------------------------------
`define _UART_LSR_DATA_READY_       0     // High when RX FIFO has unread data
`define _UART_LSR_THRE_             5     // TX Holding Register Empty
`define _UART_LSR_TEMT_             6     // TX Empty (FIFO and Shift Register)

// ---------------------------------------------------------
// System Configuration & Default Baud
// ---------------------------------------------------------
`define _DATA_WIDTH_UART_           8
`define _UART_BAUDRATE_INIT_        115200

`ifndef FPGA_FULL
    `define _UART_MAIN_CLOCK_FREQ_  75000000 // 100 MHz Default
`else
    `define _UART_MAIN_CLOCK_FREQ_  75000000  // 50 MHz for full FPGA synth
`endif

`define _UART_BAUDRATE_DIV_INIT_    (`_UART_MAIN_CLOCK_FREQ_ / `_UART_BAUDRATE_INIT_)

`endif // __AXI4L_UART_REGISTERS_VH__