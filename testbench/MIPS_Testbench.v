`timescale 1ns/1ps
module MIPS_Testbench;
    reg clk;
    reg reset;
    wire [31:0] pc_out;
    wire [31:0] instruction;
    integer cycles;
    reg [31:0] expected_pc [0:9];

    MIPS_Top dut(
        .clk(clk),
        .reset(reset),
        .pc_out(pc_out),
        .instruction(instruction)
    );

    initial begin
        $dumpfile("build/mips_wave.vcd");
        $dumpvars(0, MIPS_Testbench);
    end

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        // Expected PC after each executed instruction.
        expected_pc[0] = 32'd4;
        expected_pc[1] = 32'd8;
        expected_pc[2] = 32'd12;
        expected_pc[3] = 32'd16;
        expected_pc[4] = 32'd20;
        expected_pc[5] = 32'd24;
        expected_pc[6] = 32'd28;
        expected_pc[7] = 32'd36; // BEQ Taken: skip instruction at PC=32.
        expected_pc[8] = 32'd40; // BEQ Not Taken: continue sequentially.
        expected_pc[9] = 32'd44; // Final ADD has executed.

        reset = 1'b1;
        cycles = 0;

        // Synchronous reset initializes PC and architectural registers.
        @(posedge clk);
        #1;
        if (pc_out !== 32'd0)
            $fatal(1, "PC synchronous reset failed");
        reset = 1'b0;

        // Deterministic input operands for the integration program.
        dut.u_regfile.registers[9]  = 32'd7;   // $t1
        dut.u_regfile.registers[10] = 32'd5;   // $t2
        dut.u_regfile.registers[24] = 32'd99;  // sentinel: BEQ Taken must skip write
        dut.u_regfile.registers[0]  = 32'd0;

        // Execute 10 instructions; the taken branch skips one instruction.
        repeat (10) begin
            @(posedge clk);
            #1;
            if (pc_out !== expected_pc[cycles])
                $fatal(1, "PC mismatch at cycle %0d: expected %08h, got %08h",
                       cycles + 1, expected_pc[cycles], pc_out);
            cycles = cycles + 1;
            $display("cycle=%0d pc=%08h instruction=%08h",
                     cycles, pc_out, instruction);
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

        // Branch checks: Taken skips $t8 write; Not Taken executes the next ADD.
        if (dut.u_regfile.registers[24] !== 32'd99) $fatal(1, "BEQ Taken failed");
        if (dut.u_regfile.registers[25] !== 32'd12) $fatal(1, "BEQ Not Taken execution failed");

        // $zero must remain zero and PC must advance past the final instruction.
        if (dut.u_regfile.registers[0] !== 32'd0) $fatal(1, "$zero invariant failed");
        if (pc_out !== 32'd44) $fatal(1, "Final PC sequence failed");

        $display("PASS: MIPS Single-Cycle integration checks passed (%0d cycles).", cycles);
        $finish;
    end
endmodule
