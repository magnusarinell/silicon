module my_soc (
    input  wire       clk,
    input  wire       rst_n,
    output reg  [3:0] leds,
    output reg        uart_tx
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

    reg [9:0] uart_shift;
    reg [3:0] uart_bits;
    reg [3:0] uart_div;
    wire      uart_busy = (uart_bits != 0);

    always @(posedge clk) begin
        if (!rst_n) begin
            uart_tx    <= 1'b1;
            uart_shift <= 10'h3ff;
            uart_bits  <= 4'd0;
            uart_div   <= 4'd0;
        end else if (uart_busy) begin
            if (uart_div == 4'd15) begin
                uart_div   <= 4'd0;
                uart_tx    <= uart_shift[0:0];
                uart_shift <= {1'b1, uart_shift[9:1]};
                uart_bits  <= uart_bits - 1;
            end else begin
                uart_div <= uart_div + 1;
            end
        end else if (mem_valid && !mem_ready && mem_addr == 32'h3000_0000 && mem_wstrb != 0) begin
            uart_shift <= {1'b1, mem_wdata[7:0], 1'b0};
            uart_bits  <= 4'd10;
            uart_div   <= 4'd0;
        end
    end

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
                    4'h3: mem_rdata <= {31'b0, uart_busy};
                    default: mem_rdata <= 32'h0;
                endcase
            end
        end
    end
endmodule
