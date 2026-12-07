`timescale 1ns/1ps
module MIPS_Testbench;
    reg clk;
    reg reset;
    wire [31:0] pc_out;
    wire [31:0] instruction;
    integer cycles;

    MIPS_Top dut(
        .clk(clk),
        .reset(reset),
        .pc_out(pc_out),
        .instruction(instruction)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        reset = 1'b1;
        cycles = 0;

        // Synchronous reset initializes the architectural register file.
        @(posedge clk);
        #1;
        reset = 1'b0;

        // Deterministic input operands for the integration program.
        dut.u_regfile.registers[9]  = 32'd7;   // $t1
        dut.u_regfile.registers[10] = 32'd5;   // $t2
        dut.u_regfile.registers[24] = 32'd99;  // sentinel: branch must skip write
        dut.u_regfile.registers[0]  = 32'd0;

        // Execute 11 instructions, including taken and not-taken BEQ.
        repeat (11) begin
            @(posedge clk);
            #1;
            cycles = cycles + 1;
            $display("cycle=%0d pc=%08h instruction=%08h", cycles, pc_out, instruction);
        end

        // R-type checks: ADD, SUB, AND, OR, signed SLT.
        if (dut.u_regfile.registers[8] !== 32'd12)  $fatal(1, "ADD failed");
        if (dut.u_regfile.registers[11] !== 32'd2)  $fatal(1, "SUB failed");
        if (dut.u_regfile.registers[12] !== 32'd5)  $fatal(1, "AND failed");
        if (dut.u_regfile.registers[13] !== 32'd7)  $fatal(1, "OR failed");
        if (dut.u_regfile.registers[14] !== 32'd1)  $fatal(1, "SLT failed");

        // Memory checks: SW followed by LW at word address zero.
        if (dut.u_dmem.memory[0] !== 32'd12)        $fatal(1, "SW failed");
        if (dut.u_regfile.registers[15] !== 32'd12) $fatal(1, "LW failed");

        // Branch checks: first BEQ is taken (skip $t8 write); second is not taken.
        if (dut.u_regfile.registers[24] !== 32'd99) $fatal(1, "BEQ taken failed");
        if (dut.u_regfile.registers[25] !== 32'd0)  $fatal(1, "post-BEQ execution failed");

        // $zero must remain zero and PC must advance past the final instruction.
        if (dut.u_regfile.registers[0] !== 32'd0)   $fatal(1, "$zero invariant failed");
        if (pc_out !== 32'd48)                      $fatal(1, "PC sequence failed");

        $display("PASS: MIPS Single-Cycle integration checks passed (%0d cycles).", cycles);
        $finish;
    end
endmodule
