`timescale 1ns/1ps
module MIPS_SampleProgram_Testbench;
    reg clk; reg reset;
    wire [31:0] pc_out; wire [31:0] instruction;
    MIPS_Top dut(.clk(clk), .reset(reset), .pc_out(pc_out), .instruction(instruction));
    initial begin $dumpfile("build/mips_sample_program_wave.vcd"); $dumpvars(0, MIPS_SampleProgram_Testbench); end
    initial begin clk=1'b0; forever #5 clk=~clk; end
    task step;
        input [31:0] expected_pc, expected_instruction, expected_next_pc;
        input integer number;
        reg [31:0] sampled_pc, sampled_instruction;
        begin
            @(negedge clk); sampled_pc=pc_out; sampled_instruction=instruction;
            if(sampled_pc !== expected_pc) $fatal(1,"Step %0d: expected PC %08h, got %08h",number,expected_pc,sampled_pc);
            if(sampled_instruction !== expected_instruction) $fatal(1,"Step %0d: expected instruction %08h, got %08h",number,expected_instruction,sampled_instruction);
            @(posedge clk); #1;
            if(pc_out !== expected_next_pc) $fatal(1,"Step %0d: expected next PC %08h, got %08h",number,expected_next_pc,pc_out);
            $display("sample_step=%0d pc=%08h instruction=%08h next_pc=%08h",number,sampled_pc,sampled_instruction,pc_out);
        end
    endtask
    initial begin
        reset=1'b1; @(posedge clk); #1;
        if(pc_out !== 32'd0) $fatal(1,"Synchronous reset failed");
        reset=1'b0;
        // Replace default images after time-zero initialization and before first fetch.
        $readmemh("program/test_program.mem",dut.u_imem.memory);
        $readmemh("program/data_init.mem",dut.u_dmem.memory);
        step(32'h00,32'h8C080000,32'h04,1); if(dut.u_regfile.registers[8] !== 32'd8) $fatal(1,"LW t0 failed");
        step(32'h04,32'h8D09FFFC,32'h08,2); if(dut.u_regfile.registers[9] !== 32'd5) $fatal(1,"LW negative offset failed");
        step(32'h08,32'h8C0A0008,32'h0C,3); if(dut.u_regfile.registers[10] !== 32'hFFFFFFFD) $fatal(1,"LW negative data failed");
        step(32'h0C,32'h01095820,32'h10,4); if(dut.u_regfile.registers[11] !== 32'd13) $fatal(1,"ADD failed");
        step(32'h10,32'h01096022,32'h14,5); if(dut.u_regfile.registers[12] !== 32'd3) $fatal(1,"SUB failed");
        step(32'h14,32'h01696824,32'h18,6); if(dut.u_regfile.registers[13] !== 32'd5) $fatal(1,"AND failed");
        step(32'h18,32'h01097025,32'h1C,7); if(dut.u_regfile.registers[14] !== 32'd13) $fatal(1,"OR failed");
        step(32'h1C,32'h0149782A,32'h20,8); if(dut.u_regfile.registers[15] !== 32'd1) $fatal(1,"Signed SLT failed");
        step(32'h20,32'h01090020,32'h24,9); if(dut.u_regfile.registers[0] !== 32'd0) $fatal(1,"$zero protection failed");
        step(32'h24,32'hAC0B000C,32'h28,10); if(dut.u_dmem.memory[3] !== 32'd13) $fatal(1,"SW failed");
        step(32'h28,32'h11090002,32'h2C,11); if(dut.u_regfile.registers[11] !== 32'd13) $fatal(1,"BEQ not-taken path failed");
        step(32'h2C,32'h116E0001,32'h34,12); if(dut.u_regfile.registers[11] !== 32'd13) $fatal(1,"BEQ taken failed to skip trap instruction");
        step(32'h34,32'hAC0F0010,32'h38,13); if(dut.u_dmem.memory[4] !== 32'd1) $fatal(1,"Final SW failed");
        if(dut.u_regfile.registers[0] !== 32'd0) $fatal(1,"$zero invariant failed");
        $display("PASS: sample program completed (13 executed instructions; one BEQ-skipped instruction)."); $finish;
    end
endmodule
