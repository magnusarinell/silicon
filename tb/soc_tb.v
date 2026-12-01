module soc_tb;
    reg clk = 0;
    reg rst_n = 0;
    wire [3:0] leds;

    my_soc dut (
        .clk   (clk),
        .rst_n (rst_n),
        .leds  (leds)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("build/soc.vcd");
        $dumpvars(0, soc_tb);
        #25 rst_n = 1;      // Släpp reset så att RISC-V-kärnan vaknar!
        #10000 $finish;      // Kör i 200 klockcykler
    end
endmodule
