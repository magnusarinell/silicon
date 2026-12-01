module my_soc (
    input  wire       clk,
    input  wire       rst_n,
    output reg  [3:0] leds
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

    // Programminne (64 x 32-bitars ord) som laddas direkt fran GCC-bygget!
    reg [31:0] rom [0:63];
    initial begin
        $readmemh("build/firmware.hex", rom);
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
                if (mem_addr == 32'h1000_0000 && mem_wstrb != 0) begin
                    leds <= mem_wdata[3:0];
                end else begin
                    mem_rdata <= rom[mem_addr[7:2]];
                end
            end
        end
    end
endmodule
