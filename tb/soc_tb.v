module soc_tb;
    reg clk = 0;
    reg rst_n = 0;
    wire [3:0] leds;
    wire uart_tx;
    reg  uart_rx = 1; // UART idle ar hog

    my_soc dut (
        .clk     (clk),
        .rst_n   (rst_n),
        .leds    (leds),
        .uart_tx (uart_tx),
        .uart_rx (uart_rx)
    );

    always #5 clk = ~clk;

    // Task som simulerar att en dator skickar ett tecken in i chipet pa uart_rx
    task send_uart_byte(input [7:0] data);
        integer b;
        begin
            uart_rx = 0; #160; // Startbit
            for (b = 0; b < 8; b = b + 1) begin
                uart_rx = data[b];
                #160;
            end
            uart_rx = 1; #320; // Stoppbit + paus
        end
    endtask

    // Lyssnare som skriver ut allt chipet svarar pa uart_tx i terminalen
    reg [7:0] rx_byte;
    integer i;
    initial begin
        @(posedge rst_n);
        forever begin
            @(negedge uart_tx);
            #80;
            for (i = 0; i < 8; i = i + 1) begin
                #160;
                rx_byte[i] = uart_tx;
            end
            #160;
            $write("%c", rx_byte);
        end
    end

    initial begin
        $dumpfile("build/soc.vcd");
        $dumpvars(0, soc_tb);
        #25 rst_n = 1;
        #60000;                  // Lat chipet skriva ut valkomsttexten forst
        send_uart_byte("1");     // Skicka '1' in i chipet!
        #40000;
        send_uart_byte("2");     // Skicka '2' in i chipet!
        #40000;
        send_uart_byte("A");     // Skicka 'A' in i chipet!
        #40000;
        $display("\n--- Simulering klar ---");
        $finish;
    end
endmodule
