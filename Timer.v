`timescale 1ns / 1ps

module system_timer (
    // Clock and Reset
    input  wire        clk_i,          
    input  wire        rst_i,          

    // Configuration Interface (Write)
    input  wire        cfg_awvalid_i,  
    input  wire [31:0] cfg_awaddr_i,   
    output wire        cfg_awready_o,  
    input  wire        cfg_wvalid_i,   
    input  wire [31:0] cfg_wdata_i,    
    input  wire [3:0]  cfg_wstrb_i,    
    output wire        cfg_wready_o,   
    output reg         cfg_bvalid_o,   
    output wire [1:0]  cfg_bresp_o,    
    input  wire        cfg_bready_i,   

    // Configuration Interface (Read)
    input  wire        cfg_arvalid_i,  
    input  wire [31:0] cfg_araddr_i,   
    output wire        cfg_arready_o,  
    output reg         cfg_rvalid_o,   
    output reg  [31:0] cfg_rdata_o,    
    output wire [1:0]  cfg_rresp_o,    
    input  wire        cfg_rready_i,   

    // Interrupt Output
    output wire        timer_irq          
);

    // ==========================================
    // Internal Registers (Memory Map)
    // ==========================================
    (* keep = "true" *) reg [31:0] timer_ctrl0_q; // 0x00
    (* keep = "true" *) reg [31:0] timer_cmp0_q;  // 0x04
    (* keep = "true" *) reg [31:0] timer_val0_q;  // 0x08
    (* keep = "true" *) reg        timer0_intr_status_q; // 0x0C (Interrupt Status/Clear)
    
    (* keep = "true" *) reg [31:0] timer_ctrl1_q; // 0x10
    (* keep = "true" *) reg [31:0] timer_cmp1_q;  // 0x14
    (* keep = "true" *) reg [31:0] timer_val1_q;  // 0x18
    (* keep = "true" *) reg        timer1_intr_status_q; // 0x1C (Interrupt Status/Clear)

    // Extract Control Bits 
    wire timer_ctrl0_enable_w    = timer_ctrl0_q[0];
    wire timer_ctrl0_interrupt_w = timer_ctrl0_q[1];
    
    wire timer_ctrl1_enable_w    = timer_ctrl1_q[0];
    wire timer_ctrl1_interrupt_w = timer_ctrl1_q[1];

    // ==========================================
    // AXI-Lite Interface Logic
    // ==========================================
    assign cfg_awready_o = 1'b1;
    assign cfg_wready_o  = 1'b1;
    assign cfg_arready_o = 1'b1;
    assign cfg_bresp_o   = 2'b00; 
    assign cfg_rresp_o   = 2'b00; 

    wire write_en = cfg_awvalid_i && cfg_wvalid_i;

    // AXI4-Lite Write Response Logic (B Channel)
    always @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            cfg_bvalid_o <= 1'b0;
        end else if (cfg_awvalid_i && cfg_wvalid_i && !cfg_bvalid_o) begin
            cfg_bvalid_o <= 1'b1;
        end else if (cfg_bready_i && cfg_bvalid_o) begin
            cfg_bvalid_o <= 1'b0;
        end
    end
    
    // AXI4-Lite Read Data & Response Logic (R Channel)
    always @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            cfg_rvalid_o <= 1'b0;
            cfg_rdata_o  <= 32'd0;
        end else if (cfg_arvalid_i && cfg_arready_o && !cfg_rvalid_o) begin
            cfg_rvalid_o <= 1'b1;
            case (cfg_araddr_i[7:0])
                8'h00: cfg_rdata_o <= timer_ctrl0_q;
                8'h04: cfg_rdata_o <= timer_cmp0_q;  
                8'h08: cfg_rdata_o <= timer_val0_q;  
                8'h0C: cfg_rdata_o <= {31'd0, timer0_intr_status_q}; // Read Status
                
                8'h10: cfg_rdata_o <= timer_ctrl1_q; 
                8'h14: cfg_rdata_o <= timer_cmp1_q;  
                8'h18: cfg_rdata_o <= timer_val1_q;
                8'h1C: cfg_rdata_o <= {31'd0, timer1_intr_status_q}; // Read Status
                default: cfg_rdata_o <= 32'd0;
            endcase
        end else if (cfg_rready_i && cfg_rvalid_o) begin
            cfg_rvalid_o <= 1'b0;
        end
    end

    // ==========================================
    // Timer 0 Logic (Periodic Auto-Reload)
    // ==========================================
    always @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            timer_ctrl0_q <= 32'd0;
            timer_cmp0_q  <= 32'd0;
            timer_val0_q  <= 32'd0;
        end else begin
            // 1. Auto-Reload Increment Logic
            if (timer_ctrl0_enable_w) begin
                if (timer_val0_q == timer_cmp0_q) begin
                    timer_val0_q <= 32'd0; // Auto-reload to 0 when target is hit!
                end else begin
                    timer_val0_q <= timer_val0_q + 1'b1;
                end
            end

            // 2. Write Logic 
            if (write_en) begin
                case (cfg_awaddr_i[7:0])
                    8'h00: timer_ctrl0_q <= cfg_wdata_i;
                    8'h04: timer_cmp0_q  <= cfg_wdata_i;
                    8'h08: timer_val0_q  <= cfg_wdata_i; 
                    default: ; 
                endcase
            end 
        end
    end
    
    // ==========================================
    // Timer 1 Logic (Periodic Auto-Reload)
    // ==========================================
    always @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            timer_ctrl1_q <= 32'd0;
            timer_cmp1_q  <= 32'd0;
            timer_val1_q  <= 32'd0;
        end else begin
            if (timer_ctrl1_enable_w) begin
                if (timer_val1_q == timer_cmp1_q) begin
                    timer_val1_q <= 32'd0; // Auto-reload to 0 when target is hit!
                end else begin
                    timer_val1_q <= timer_val1_q + 1'b1;
                end
            end

            if (write_en) begin
                case (cfg_awaddr_i[7:0])
                    8'h10: timer_ctrl1_q <= cfg_wdata_i;
                    8'h14: timer_cmp1_q  <= cfg_wdata_i;
                    8'h18: timer_val1_q  <= cfg_wdata_i; 
                    default: ;
                endcase
            end 
        end
    end

    // ==========================================
    // Interrupt Status & Clearing Logic
    // ==========================================
    wire timer0_irq_pulse = (timer_val0_q == timer_cmp0_q) && timer_ctrl0_interrupt_w && timer_ctrl0_enable_w;
    wire timer1_irq_pulse = (timer_val1_q == timer_cmp1_q) && timer_ctrl1_interrupt_w && timer_ctrl1_enable_w;

    always @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            timer0_intr_status_q <= 1'b0;
            timer1_intr_status_q <= 1'b0;
        end else begin
            // 1. Set flags high when timer hits the target pulse
            if (timer0_irq_pulse) timer0_intr_status_q <= 1'b1;
            if (timer1_irq_pulse) timer1_intr_status_q <= 1'b1;
            
            // 2. Clear flags when the testbench AXI writes to the specific Status Address (0x0C or 0x1C)
            if (write_en) begin
                if (cfg_awaddr_i[7:0] == 8'h0C) timer0_intr_status_q <= 1'b0;
                if (cfg_awaddr_i[7:0] == 8'h1C) timer1_intr_status_q <= 1'b0;
            end
        end
    end

    // The physical output pin is HIGH if either timer is actively requesting an interrupt
    reg intr_q;
    always @ (posedge clk_i or posedge rst_i) begin 
        if (rst_i) begin
            intr_q <= 1'b0; 
        end else begin 
            intr_q <= timer0_intr_status_q || timer1_intr_status_q; 
        end
    end

    assign timer_irq = intr_q;

endmodule