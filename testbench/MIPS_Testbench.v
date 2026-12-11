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
        $dumpfile("build/mips_wave.vcd");
        $dumpvars(0, MIPS_Testbench);
    end

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Capture the instruction while its PC is still active, then check
    // the architectural state after the rising edge commits the instruction.
    task execute_and_check;
        input [31:0] expected_pc_before;
        input [31:0] expected_instruction;
        input [31:0] expected_pc_after;
        input integer cycle_number;
        reg [31:0] sampled_pc;
        reg [31:0] sampled_instruction;
        begin
            @(negedge clk);
            sampled_pc = pc_out;
            sampled_instruction = instruction;

            if (sampled_pc !== expected_pc_before)
                $fatal(1, "PC before cycle %0d: expected %08h, got %08h",
                       cycle_number, expected_pc_before, sampled_pc);
            if (sampled_instruction !== expected_instruction)
                $fatal(1, "Instruction at PC %08h: expected %08h, got %08h",
                       sampled_pc, expected_instruction, sampled_instruction);

            @(posedge clk);
            #1;
            if (pc_out !== expected_pc_after)
                $fatal(1, "PC after cycle %0d: expected %08h, got %08h",
                       cycle_number, expected_pc_after, pc_out);

            $display("cycle=%0d pc=%08h instruction=%08h next_pc=%08h",
                     cycle_number, sampled_pc, sampled_instruction, pc_out);
        end
    endtask

    initial begin
        reset = 1'b1;
        cycles = 0;

        // Synchronous reset initializes PC and architectural registers.
        @(posedge clk);
        #1;
        if (pc_out !== 32'd0)
            $fatal(1, "PC synchronous reset failed");
        reset = 1'b0;

        // Deterministic input operands for the integration program.
        // Hierarchical initialization is intentionally limited to test setup.
        dut.u_regfile.registers[9]  = 32'd7;   // $t1
        dut.u_regfile.registers[10] = 32'd5;   // $t2
        dut.u_regfile.registers[24] = 32'd99;  // Sentinel for taken BEQ.
        dut.u_regfile.registers[0]  = 32'd0;

        // R-type instructions: ADD, SUB, AND, OR and signed SLT.
        execute_and_check(32'd0,  32'h012A4020, 32'd4,  1);
        if (dut.u_regfile.registers[8] !== 32'd12) $fatal(1, "ADD failed");

        execute_and_check(32'd4,  32'h012A5822, 32'd8,  2);
        if (dut.u_regfile.registers[11] !== 32'd2) $fatal(1, "SUB failed");

        execute_and_check(32'd8,  32'h012A6024, 32'd12, 3);
        if (dut.u_regfile.registers[12] !== 32'd5) $fatal(1, "AND failed");

        execute_and_check(32'd12, 32'h012A6825, 32'd16, 4);
        if (dut.u_regfile.registers[13] !== 32'd7) $fatal(1, "OR failed");

        execute_and_check(32'd16, 32'h0149702A, 32'd20, 5);
        if (dut.u_regfile.registers[14] !== 32'd1) $fatal(1, "SLT failed");

        // SW followed by LW at word address zero.
        execute_and_check(32'd20, 32'hAC080000, 32'd24, 6);
        if (dut.u_dmem.memory[0] !== 32'd12) $fatal(1, "SW failed");

        execute_and_check(32'd24, 32'h8C0F0000, 32'd28, 7);
        if (dut.u_regfile.registers[15] !== 32'd12) $fatal(1, "LW failed");

        // Taken BEQ skips the instruction at PC=32.
        execute_and_check(32'd28, 32'h11E80001, 32'd36, 8);
        if (dut.u_regfile.registers[24] !== 32'd99)
            $fatal(1, "BEQ Taken failed");

        // Not-taken BEQ falls through to the final ADD.
        execute_and_check(32'd36, 32'h11EB0001, 32'd40, 9);

        execute_and_check(32'd40, 32'h012AC820, 32'd44, 10);
        if (dut.u_regfile.registers[25] !== 32'd12)
            $fatal(1, "Instruction after BEQ Not Taken failed");

        if (dut.u_regfile.registers[0] !== 32'd0)
            $fatal(1, "$zero invariant failed");

        $display("PASS: MIPS integration checks passed (10 executed instructions).");
        $finish;
    end
endmodule
