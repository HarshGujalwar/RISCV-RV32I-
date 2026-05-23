`ifndef __AXI4L_UART_SYS_CFG_VH__
`define __AXI4L_UART_SYS_CFG_VH__

// ---------------------------------------------------------
// AXI4-Lite Interface Sizing
// ---------------------------------------------------------
`define _AXI_UART_DATA_WIDTH_       32
`define _AXI_UART_ADDR_WIDTH_       5
`define _AXI_UART_RESP_WIDTH_       2
`define _AXI_UART_ID_WIDTH_         12

// ---------------------------------------------------------
// Internal Buffer & Timing Limits
// ---------------------------------------------------------
`define _AXI_UART_FIFO_DEPTH_       4
`define _AXI_UART_DIV_WIDTH_        32
`define _AXI_UART_DEADLOCK_         2**20

`endif // __AXI4L_UART_SYS_CFG_VH__