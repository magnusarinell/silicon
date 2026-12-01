module audio_tb;
    reg clk = 0;
    reg rst_n = 0;
    wire [3:0] leds;
    wire uart_tx;
    wire [5:0] dac_out;

    my_soc dut (
        .clk     (clk),
        .rst_n   (rst_n),
        .leds    (leds),
        .uart_tx (uart_tx),
        .uart_rx (1'b1),
        .dac_out (dac_out)
    );

    // 1 MHz klocka (500 ns halva perioden)
    always #500 clk = ~clk;

    integer f;
    initial begin
        f = $fopen("build/dac_samples.txt", "w");
        #2500 rst_n = 1;
        // Kor tills LEDS == 4'hF (nar melodin ar slut)
        wait(leds == 4'hF);
        #50000;
        $fclose(f);
        $display("Digital synth klar! Skickar vidare till analog R-2R DAC...");
        $finish;
    end

    // Sampla digitala DAC-pinnarna vid 44.1 kHz (~var 22675 ns)
    always begin
        #22675;
        if (rst_n)
            $fwrite(f, "%0d %0d\n", $time, dac_out);
    end
endmodule
