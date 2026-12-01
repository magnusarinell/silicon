module my_soc (
    input  wire       clk,
    input  wire       rst_n,
    output reg  [3:0] leds,
    output reg        uart_tx,
    input  wire       uart_rx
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

    // 1. ROM (1 KB) & RAM (256 Byte)
    reg [31:0] rom [0:255];
    initial begin
        $readmemh("build/firmware.hex", rom);
    end
    reg [31:0] ram [0:63];

    // 2. UART TX (Sandare)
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

    // 3. UART RX (Mottagare)
    reg [1:0] rx_state; // 0=Idle, 1=Startbit, 2=Data, 3=Stoppbit
    reg [3:0] rx_div;
    reg [2:0] rx_bit_idx;
    reg [7:0] rx_shift;
    reg [7:0] rx_data;
    reg       rx_valid;

    always @(posedge clk) begin
        if (!rst_n) begin
            rx_state   <= 2'd0;
            rx_div     <= 4'd0;
            rx_bit_idx <= 3'd0;
            rx_shift   <= 8'd0;
            rx_data    <= 8'd0;
            rx_valid   <= 1'b0;
        end else begin
            // Nollstall rx_valid nar CPU:n laser fran UART-registret
            if (mem_valid && !mem_ready && mem_addr == 32'h3000_0000 && mem_wstrb == 0) begin
                rx_valid <= 1'b0;
            end

            case (rx_state)
                2'd0: begin // Vanta pa startbit (lag)
                    if (uart_rx == 1'b0) begin
                        rx_state <= 2'd1;
                        rx_div   <= 4'd0;
                    end
                end
                2'd1: begin // Mitten av startbit (8 klockcykler)
                    if (rx_div == 4'd7) begin
                        rx_state   <= 2'd2;
                        rx_div     <= 4'd0;
                        rx_bit_idx <= 3'd0;
                    end else begin
                        rx_div <= rx_div + 1;
                    end
                end
                2'd2: begin // Las in 8 databitar var 16:e klockcykel
                    if (rx_div == 4'd15) begin
                        rx_div   <= 4'd0;
                        rx_shift <= {uart_rx, rx_shift[7:1]};
                        if (rx_bit_idx == 3'd7)
                            rx_state <= 2'd3;
                        else
                            rx_bit_idx <= rx_bit_idx + 1;
                    end else begin
                        rx_div <= rx_div + 1;
                    end
                end
                2'd3: begin // Stoppbit (16 klockcykler) -> spara byte!
                    if (rx_div == 4'd15) begin
                        rx_state <= 2'd0;
                        rx_data  <= rx_shift;
                        rx_valid <= 1'b1;
                    end else begin
                        rx_div <= rx_div + 1;
                    end
                end
            endcase
        end
    end

    // 4. Buss- och adressavkodare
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
                    4'h3: mem_rdata <= {16'b0, rx_data, 6'b0, rx_valid, tx_busy};
                    default: mem_rdata <= 32'h0;
                endcase
            end
        end
    end
endmodule
