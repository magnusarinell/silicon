module tiny_cpu (
    input wire clk,
    input wire rst,
    output wire [7:0] out_r0
);
    reg [3:0] pc;
    reg [7:0] r0, r1, r2, r3;

    // Litet program-ROM (Maskinkod: [7:6]=Opcode, [5:4]=Dest, [3:0]=Imm/Src)
    reg [7:0] instr;
    always @(*) begin
        case (pc)
            4'd0: instr = 8'b00_00_0001; // LOAD R0, 1  (R0 = 1)
            4'd1: instr = 8'b00_01_0010; // LOAD R1, 2  (R1 = 2)
            4'd2: instr = 8'b01_00_0001; // ADD  R0, R1 (R0 = R0 + R1)
            4'd3: instr = 8'b11_00_0010; // JMP  2      (Loopa tillbaka till rad 2!)
            default: instr = 8'b00_00_0000;
        endcase
    end

    wire [1:0] opcode = instr[7:6];
    wire [1:0] rd     = instr[5:4];
    wire [1:0] rs     = instr[1:0];
    wire [3:0] imm    = instr[3:0];

    // Välj värde från källregister (rs)
    reg [7:0] src_val;
    always @(*) begin
        case (rs)
            2'd0: src_val = r0;
            2'd1: src_val = r1;
            2'd2: src_val = r2;
            2'd3: src_val = r3;
        endcase
    end

    // Välj värde från målregister (rd)
    reg [7:0] dst_val;
    always @(*) begin
        case (rd)
            2'd0: dst_val = r0;
            2'd1: dst_val = r1;
            2'd2: dst_val = r2;
            2'd3: dst_val = r3;
        endcase
    end

    // Räkna ut resultat i ALU:n
    wire [7:0] alu_res = (opcode == 2'b00) ? {4'b0000, imm} :
                         (opcode == 2'b01) ? (dst_val + src_val) :
                         (opcode == 2'b10) ? (dst_val - src_val) : dst_val;

    // Uppdatera register och programräknare på varje klockpuls
    always @(posedge clk) begin
        if (rst) begin
            pc <= 0;
            r0 <= 0; r1 <= 0; r2 <= 0; r3 <= 0;
        end else begin
            if (opcode != 2'b11) begin
                case (rd)
                    2'd0: r0 <= alu_res;
                    2'd1: r1 <= alu_res;
                    2'd2: r2 <= alu_res;
                    2'd3: r3 <= alu_res;
                endcase
                pc <= pc + 1;
            end else begin
                pc <= imm; // JMP
            end
        end
    end

    assign out_r0 = r0;
endmodule
