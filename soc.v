module my_soc (
    input  wire       clk,
    input  wire       rst_n,
    output reg  [3:0] leds
);
    // Bussignaler från RISC-V-kärnan
    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;

    // 1. Själva RISC-V-kärnan (PicoRV32)
    picorv32 #(
        .ENABLE_COUNTERS(0),
        .ENABLE_REGS_16_31(0), // RV32E-läge (16 register) gör simulering & syntes extra snabb!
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

    // 2. Programminne (ROM) med äkta 32-bitars RISC-V-maskinkod
    // Programmet motsvarar i C:
    //   volatile uint32_t *LEDS = (uint32_t*)0x10000000;
    //   uint32_t x = 0;
    //   while (1) { x = x + 1; *LEDS = x; }
    reg [31:0] rom_data;
    always @(*) begin
        case (mem_addr[4:2])
            3'd0: rom_data = 32'h100002b7; // lui  x5, 0x10000     (x5 = LED-adressen 0x10000000)
            3'd1: rom_data = 32'h00000313; // addi x6, x0, 0       (x6 = 0, vår räknare)
            3'd2: rom_data = 32'h00130313; // addi x6, x6, 1       (x6 = x6 + 1)
            3'd3: rom_data = 32'h0062a023; // sw   x6, 0(x5)       (skriv x6 till *LEDS!)
            3'd4: rom_data = 32'hff9ff06f; // j    -8              (hoppa tillbaka till rad 2)
            default: rom_data = 32'h00000013; // nop
        endcase
    end

    // 3. Adressavkodare + din egen LED-peripheral (Memory-Mapped I/O)
    always @(posedge clk) begin
        if (!rst_n) begin
            leds      <= 4'b0000;
            mem_ready <= 1'b0;
            mem_rdata <= 32'h0;
        end else begin
            mem_ready <= 1'b0;
            if (mem_valid && !mem_ready) begin
                mem_ready <= 1'b1; // Svara kärnan att bussen är redo

                // Är adressen 0x1000_0000 och kärnan vill skriva (mem_wstrb != 0)?
                if (mem_addr == 32'h1000_0000 && mem_wstrb != 0) begin
                    leds <= mem_wdata[3:0]; // Tänd lysdioderna!
                end else begin
                    // Annars läser kärnan instruktioner från ROM (adress 0x0000_0000...)
                    mem_rdata <= rom_data;
                end
            end
        end
    end
endmodule
