module soc_tb;
    reg clk = 0;
    reg rst_n = 0;
    wire [3:0] leds;
    wire uart_tx;

    my_soc dut (
        .clk     (clk),
        .rst_n   (rst_n),
        .leds    (leds),
        .uart_tx (uart_tx)
    );

    always #5 clk = ~clk;

    // UART-avkodare i testbanken som skriver ut texten i terminalen!
    reg [7:0] rx_byte;
    integer i;
    initial begin
        @(posedge rst_n);
        forever begin
            @(negedge uart_tx); // Vanta pa startbit (hog -> lag)
            #80;                // Hoppa till mitten av startbiten (0.5 * 160 ns)
            for (i = 0; i < 8; i = i + 1) begin
                #160;           // Hoppa 1 bit-period (16 klockcykler * 10 ns)
                rx_byte[i] = uart_tx;
            end
            #160;               // Hoppa forbi stoppbiten
            $write("%c", rx_byte);
        end
    end

    initial begin
        $dumpfile("build/soc.vcd");
        $dumpvars(0, soc_tb);
        #25 rst_n = 1;
        #150000;
        $display("\n--- Simulering klar ---");
        $finish;
    end
endmodule
