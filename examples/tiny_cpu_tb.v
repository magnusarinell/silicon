module cpu_tb;
    reg clk = 0;
    reg rst = 1;
    wire [7:0] out_r0;

    tiny_cpu dut (.clk(clk), .rst(rst), .out_r0(out_r0));

    always #5 clk = ~clk;

    initial begin
        $dumpfile("cpu.vcd");
        $dumpvars(0, cpu_tb);
        #12 rst = 0;
        #120 $finish;
    end
endmodule
