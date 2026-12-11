`timescale 1ns/1ps
module MIPS_Addressing_Testbench;
    reg clk;
    reg reset;
    wire [31:0] pc_out;
    wire [31:0] instruction;

    MIPS_Top dut(
        .clk(clk),
        .reset(reset),
        .pc_out(pc_out),
        .instruction(instruction)
    );

    initial begin
        $dumpfile("build/mips_addressing_wave.vcd");
        $dumpvars(0, MIPS_Addressing_Testbench);
    end

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task step;
        input [31:0] expected_pc_before;
        input [31:0] expected_instruction;
        input [31:0] expected_pc_after;
        input integer step_number;
        reg [31:0] sampled_pc;
        reg [31:0] sampled_instruction;
        begin
            @(negedge clk);
            sampled_pc = pc_out;
            sampled_instruction = instruction;
            if (sampled_pc !== expected_pc_before)
                $fatal(1, "Step %0d: expected PC %08h, got %08h",
                       step_number, expected_pc_before, sampled_pc);
            if (sampled_instruction !== expected_instruction)
                $fatal(1, "Step %0d: expected instruction %08h, got %08h",
                       step_number, expected_instruction, sampled_instruction);

            @(posedge clk);
            #1;
            if (pc_out !== expected_pc_after)
                $fatal(1, "Step %0d: expected next PC %08h, got %08h",
                       step_number, expected_pc_after, pc_out);
            $display("step=%0d pc=%08h instruction=%08h next_pc=%08h",
                     step_number, sampled_pc, sampled_instruction, pc_out);
        end
    endtask

    initial begin
        reset = 1'b1;

        @(posedge clk);
        #1;
        if (pc_out !== 32'd0)
            $fatal(1, "Synchronous reset failed");
        reset = 1'b0;

        // Program:
        // 0x00: LW   $2, -4($1)       ; effective address = 12
        // 0x04: SW   $2, -8($1)       ; effective address = 8
        // 0x08: ADD  $3, $0, $0
        // 0x0C: ADD  $3, $3, $4       ; first result = 1
        // 0x10: BEQ  $3, $4, -2       ; taken back to 0x0C
        // 0x0C: ADD  $3, $3, $4       ; second result = 2
        // 0x10: BEQ  $3, $4, -2       ; not taken, continue to 0x14
        // 0x14: LW   $5, -8($1)       ; read back the word written by SW
        dut.u_imem.memory[0] = 32'h8C22FFFC;
        dut.u_imem.memory[1] = 32'hAC22FFF8;
        dut.u_imem.memory[2] = 32'h00001820;
        dut.u_imem.memory[3] = 32'h00641820;
        dut.u_imem.memory[4] = 32'h1064FFFE;
        dut.u_imem.memory[5] = 32'h8C25FFF8;

        // Test fixture: base address 16, increment 1, initial data at address 12.
        dut.u_regfile.registers[1] = 32'd16;
        dut.u_regfile.registers[4] = 32'd1;
        dut.u_dmem.memory[3] = 32'h12345678;
        dut.u_regfile.registers[0] = 32'd0;

        step(32'd0,  32'h8C22FFFC, 32'd4,  1);
        if (dut.u_regfile.registers[2] !== 32'h12345678)
            $fatal(1, "LW with negative immediate failed");

        step(32'd4,  32'hAC22FFF8, 32'd8,  2);
        if (dut.u_dmem.memory[2] !== 32'h12345678)
            $fatal(1, "SW with negative immediate failed");

        step(32'd8,  32'h00001820, 32'd12, 3);
        if (dut.u_regfile.registers[3] !== 32'd0)
            $fatal(1, "ADD initialization failed");

        step(32'd12, 32'h00641820, 32'd16, 4);
        if (dut.u_regfile.registers[3] !== 32'd1)
            $fatal(1, "First loop increment failed");

        // BEQ is taken to the previous instruction (PC=12).
        step(32'd16, 32'h1064FFFE, 32'd12, 5);

        step(32'd12, 32'h00641820, 32'd16, 6);
        if (dut.u_regfile.registers[3] !== 32'd2)
            $fatal(1, "Second loop increment failed");

        // The same backward BEQ is now not taken because 2 != 1.
        step(32'd16, 32'h1064FFFE, 32'd20, 7);

        step(32'd20, 32'h8C25FFF8, 32'd24, 8);
        if (dut.u_regfile.registers[5] !== 32'h12345678)
            $fatal(1, "LW read-back after negative-offset SW failed");

        if (dut.u_regfile.registers[0] !== 32'd0)
            $fatal(1, "$zero invariant failed");

        $display("PASS: negative-offset memory and backward-branch integration checks passed.");
        $finish;
    end
endmodule
