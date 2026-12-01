module my_soc (
    input  wire       clk,
    input  wire       rst_n,
    output reg  [3:0] leds,
    output reg        uart_tx,
    input  wire       uart_rx,
    output wire [5:0] dac_out
);
    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;

    picorv32 #(
        .ENABLE_COUNTERS(0),
        .ENABLE_REGS_16_31(0),
        .ENABLE_IRQ(0)
    ) cpu (
        .clk       (clk),
        .resetn    (rst_n),
        .mem_valid (mem_valid),
        .mem_instr (mem_instr),
        .mem_ready (mem_ready),
        .mem_addr  (mem_addr),
        .mem_wdata (mem_wdata),
        .mem_wstrb (mem_wstrb),
        .mem_rdata (mem_rdata)
    );

    reg [31:0] rom [0:255];
    initial begin
        $readmemh("build/firmware.hex", rom);
    end
    reg [31:0] ram [0:63];

    // UART TX
    reg [9:0] tx_shift;
    reg [3:0] tx_bits;
    reg [3:0] tx_div;
    wire      tx_busy = (tx_bits != 0);

    always @(posedge clk) begin
        if (!rst_n) begin
            uart_tx  <= 1'b1;
            tx_shift <= 10'h3ff;
            tx_bits  <= 4'd0;
            tx_div   <= 4'd0;
        end else if (tx_busy) begin
            if (tx_div == 4'd15) begin
                tx_div   <= 4'd0;
                uart_tx  <= tx_shift[0:0];
                tx_shift <= {1'b1, tx_shift[9:1]};
                tx_bits  <= tx_bits - 1;
            end else begin
                tx_div <= tx_div + 1;
            end
        end else if (mem_valid && !mem_ready && mem_addr == 32'h3000_0000 && mem_wstrb != 0) begin
            tx_shift <= {1'b1, mem_wdata[7:0], 1'b0};
            tx_bits  <= 4'd10;
            tx_div   <= 4'd0;
        end
    end

    // Digital Sinus-synthesizer (DDS) pa adress 0x4000_0000
    reg [23:0] phase_acc;
    reg [23:0] phase_step; // 0 = tyst, annars tonhojd!

    always @(posedge clk) begin
        if (!rst_n) begin
            phase_acc  <= 24'd0;
            phase_step <= 24'd0;
        end else begin
            if (mem_valid && !mem_ready && mem_addr == 32'h4000_0000 && mem_wstrb != 0) begin
                phase_step <= mem_wdata[23:0];
            end
            if (phase_step == 24'd0)
                phase_acc <= 24'd0;
            else
                phase_acc <= phase_acc + phase_step;
        end
    end

    // 32-stegs sinustabell (6-bitars amplitud 0..63)
    reg [5:0] sine_val;
    always @(*) begin
        case (phase_acc[23:19])
            5'd0:  sine_val = 6'd32; 5'd1:  sine_val = 6'd38;
            5'd2:  sine_val = 6'd44; 5'd3:  sine_val = 6'd49;
            5'd4:  sine_val = 6'd54; 5'd5:  sine_val = 6'd58;
            5'd6:  sine_val = 6'd61; 5'd7:  sine_val = 6'd62;
            5'd8:  sine_val = 6'd63; 5'd9:  sine_val = 6'd62;
            5'd10: sine_val = 6'd61; 5'd11: sine_val = 6'd58;
            5'd12: sine_val = 6'd54; 5'd13: sine_val = 6'd49;
            5'd14: sine_val = 6'd44; 5'd15: sine_val = 6'd38;
            5'd16: sine_val = 6'd32; 5'd17: sine_val = 6'd25;
            5'd18: sine_val = 6'd19; 5'd19: sine_val = 6'd14;
            5'd20: sine_val = 6'd9;  5'd21: sine_val = 6'd5;
            5'd22: sine_val = 6'd2;  5'd23: sine_val = 6'd1;
            5'd24: sine_val = 6'd0;  5'd25: sine_val = 6'd1;
            5'd26: sine_val = 6'd2;  5'd27: sine_val = 6'd5;
            5'd28: sine_val = 6'd9;  5'd29: sine_val = 6'd14;
            5'd30: sine_val = 6'd19; 5'd31: sine_val = 6'd25;
        endcase
    end
    assign dac_out = (phase_step == 24'd0) ? 6'd32 : sine_val;

    // Bussavkodare
    always @(posedge clk) begin
        if (!rst_n) begin
            leds      <= 4'b0000;
            mem_ready <= 1'b0;
            mem_rdata <= 32'h0;
        end else begin
            mem_ready <= 1'b0;
            if (mem_valid && !mem_ready) begin
                mem_ready <= 1'b1;
                case (mem_addr[31:28])
                    4'h0: mem_rdata <= rom[mem_addr[9:2]];
                    4'h1: if (mem_wstrb != 0) leds <= mem_wdata[3:0];
                    4'h2: begin
                        if (mem_wstrb[0:0]) ram[mem_addr[7:2]][7:0]   <= mem_wdata[7:0];
                        if (mem_wstrb[1:1]) ram[mem_addr[7:2]][15:8]  <= mem_wdata[15:8];
                        if (mem_wstrb[2:2]) ram[mem_addr[7:2]][23:16] <= mem_wdata[23:16];
                        if (mem_wstrb[3:3]) ram[mem_addr[7:2]][31:24] <= mem_wdata[31:24];
                        mem_rdata <= ram[mem_addr[7:2]];
                    end
                    4'h3: mem_rdata <= {31'b0, tx_busy};
                    default: mem_rdata <= 32'h0;
                endcase
            end
        end
    end
endmodule
