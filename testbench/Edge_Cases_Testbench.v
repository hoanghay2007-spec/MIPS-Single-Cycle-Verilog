`timescale 1ns/1ps
module Edge_Cases_Testbench;
    reg clk = 0;
    always #5 clk = ~clk;

    reg [31:0] a, b;
    reg [3:0] alu_control;
    wire [31:0] alu_result;
    wire zero;
    ALU alu_dut(.a(a), .b(b), .alu_control(alu_control),
                .alu_result(alu_result), .zero(zero));

    reg [1:0] alu_op;
    reg [5:0] funct;
    wire [3:0] decoded_alu_control;
    ALU_Control alu_control_dut(.alu_op(alu_op), .funct(funct),
                                .alu_control(decoded_alu_control));

    reg [15:0] immediate;
    wire [31:0] extended_immediate;
    Sign_Extend sign_extend_dut(.immediate(immediate),
                                .extended_immediate(extended_immediate));

    reg branch_enable, zero_flag;
    reg [31:0] pc_plus4, branch_offset;
    wire branch_taken;
    wire [31:0] branch_target;
    Branch_Unit branch_dut(.branch(branch_enable), .zero(zero_flag),
        .pc_plus4(pc_plus4), .extended_immediate(branch_offset),
        .branch_taken(branch_taken), .branch_target(branch_target));

    reg [5:0] opcode;
    wire reg_dst, alu_src, mem_to_reg, reg_write, mem_read, mem_write, branch;
    wire [1:0] decoded_alu_op;
    Control_Unit control_dut(
        .opcode(opcode), .reg_dst(reg_dst), .alu_src(alu_src),
        .mem_to_reg(mem_to_reg), .reg_write(reg_write), .mem_read(mem_read),
        .mem_write(mem_write), .branch(branch), .alu_op(decoded_alu_op)
    );

    reg mem_read_en = 0, mem_write_en = 0;
    reg [31:0] address = 0, write_data = 0;
    wire [31:0] read_data;
    Data_Memory memory_dut(.clk(clk), .mem_read(mem_read_en),
        .mem_write(mem_write_en), .address(address),
        .write_data(write_data), .read_data(read_data));

    reg top_reset = 1;
    wire [31:0] top_pc, top_instruction;
    MIPS_Top top_edge_dut(.clk(clk), .reset(top_reset),
                          .pc_out(top_pc), .instruction(top_instruction));

    reg reset = 0, reg_write_en = 0;
    reg [4:0] read_reg1 = 0, read_reg2 = 0, write_reg = 0;
    reg [31:0] reg_write_data = 0;
    wire [31:0] read_data1, read_data2;
    Register_File regfile_dut(.clk(clk), .reset(reset),
        .reg_write(reg_write_en), .read_reg1(read_reg1),
        .read_reg2(read_reg2), .write_reg(write_reg),
        .write_data(reg_write_data), .read_data1(read_data1),
        .read_data2(read_data2));

    initial begin
        // Replace the first two program words to probe top-level invalid decodes.
        #1;
        top_edge_dut.u_imem.memory[0] = 32'h0022183f; // R-type, unsupported funct, rd=$3
        top_edge_dut.u_imem.memory[1] = 32'hfc040000; // unsupported opcode, rt=$4

        // Signed SLT: verify both operand orderings across zero.
        a = 32'hffffffff; b = 32'd1; alu_control = 4'b0100; #1;
        if (alu_result !== 32'd1 || zero !== 1'b0)
            $fatal(1, "SLT -1 < 1 failed");
        a = 32'd1; b = 32'hffffffff; #1;
        if (alu_result !== 32'd0 || zero !== 1'b1)
            $fatal(1, "SLT 1 < -1 failed");

        // Sign extension: positive, negative, and minimum signed immediate.
        immediate = 16'h0001; #1;
        if (extended_immediate !== 32'h00000001)
            $fatal(1, "Positive immediate sign extension failed");
        immediate = 16'hffff; #1;
        if (extended_immediate !== 32'hffffffff)
            $fatal(1, "Negative immediate sign extension failed");
        immediate = 16'h8000; #1;
        if (extended_immediate !== 32'hffff8000)
            $fatal(1, "Minimum negative immediate sign extension failed");

        // Branch control and signed negative branch displacement.
        branch_enable = 1; zero_flag = 1;
        pc_plus4 = 32'd100; branch_offset = 32'hfffffffc; #1;
        if (branch_taken !== 1'b1 || branch_target !== 32'd84)
            $fatal(1, "Taken branch with negative offset failed");
        zero_flag = 0; #1;
        if (branch_taken !== 1'b0)
            $fatal(1, "Not-taken branch control failed");
        branch_enable = 0; zero_flag = 1; #1;
        if (branch_taken !== 1'b0)
            $fatal(1, "Branch disabled control failed");

        // Unsupported ALU function/op must select the safe default.
        alu_op = 2'b10; funct = 6'b111111; #1;
        if (decoded_alu_control !== 4'b1111)
            $fatal(1, "Unsupported R-type funct decode failed");
        alu_control = decoded_alu_control; #1;
        if (alu_result !== 32'b0 || zero !== 1'b1)
            $fatal(1, "Unsupported ALU control default failed");
        alu_op = 2'b11; #1;
        if (decoded_alu_control !== 4'b1111)
            $fatal(1, "Unsupported ALUOp default failed");

        // Unsupported opcode must disable every side effect.
        opcode = 6'b111111; #1;
        if ({reg_dst, alu_src, mem_to_reg, reg_write, mem_read,
             mem_write, branch, decoded_alu_op} !== 9'b000000011)
            $fatal(1, "Unsupported opcode did not produce safe controls");

        // Memory: highest aligned word is valid; unaligned and >1KB are invalid.
        @(negedge clk);
        address = 32'd1020; write_data = 32'h12345678; mem_write_en = 1;
        @(posedge clk); #1; mem_write_en = 0;
        mem_read_en = 1; #1;
        if (read_data !== 32'h12345678) $fatal(1, "Data memory last word failed");

        address = 32'd2; #1;
        if (read_data !== 32'b0) $fatal(1, "Unaligned read must return zero");
        @(negedge clk);
        write_data = 32'hdeadbeef; mem_write_en = 1;
        @(posedge clk); #1; mem_write_en = 0;
        address = 32'd0; #1;
        if (read_data !== 32'b0) $fatal(1, "Unaligned write must be ignored");

        address = 32'd1024; #1;
        if (read_data !== 32'b0) $fatal(1, "Out-of-range read must return zero");
        @(negedge clk);
        mem_write_en = 1; write_data = 32'hcafebabe;
        @(posedge clk); #1; mem_write_en = 0;
        address = 32'd1020; #1;
        if (read_data !== 32'h12345678)
            $fatal(1, "Out-of-range write modified valid memory");

        // Unsupported instructions must not cause architectural register writes.
        @(posedge clk); #1; top_reset = 0;
        // Load non-zero sentinels after reset so an accidental write of 0 is caught.
        top_edge_dut.u_regfile.registers[3] = 32'hA5A5A5A5;
        top_edge_dut.u_regfile.registers[4] = 32'h5A5A5A5A;
        @(posedge clk); #1;
        if (top_edge_dut.u_regfile.registers[3] !== 32'hA5A5A5A5)
            $fatal(1, "Unsupported R-type funct overwrote destination register");
        @(posedge clk); #1;
        if (top_edge_dut.u_regfile.registers[4] !== 32'h5A5A5A5A)
            $fatal(1, "Unsupported opcode modified destination register");

        // Register-file reset, dual read ports, RegWrite gating, and immutable $zero.
        @(negedge clk); reset = 1;
        @(posedge clk); #1; reset = 0;
        if (read_data1 !== 32'b0)
            $fatal(1, "Register reset failed");

        // Write two independent registers, then read both ports simultaneously.
        @(negedge clk);
        reg_write_en = 1; write_reg = 5; reg_write_data = 32'h12345678;
        @(posedge clk); #1;
        @(negedge clk);
        write_reg = 6; reg_write_data = 32'h87654321;
        @(posedge clk); #1;
        reg_write_en = 0;
        read_reg1 = 5; read_reg2 = 6; #1;
        if (read_data1 !== 32'h12345678 || read_data2 !== 32'h87654321)
            $fatal(1, "Register File dual-read test failed");

        // RegWrite=0 must prevent a write.
        @(negedge clk);
        write_reg = 5; reg_write_data = 32'hffffffff; reg_write_en = 0;
        @(posedge clk); #1;
        read_reg1 = 5; #1;
        if (read_data1 !== 32'h12345678)
            $fatal(1, "Register File RegWrite=0 test failed");

        // Attempt to write $zero; its read value must remain zero.
        @(negedge clk);
        reg_write_en = 1; write_reg = 0; reg_write_data = 32'hffffffff;
        @(posedge clk); #1; reg_write_en = 0;
        read_reg1 = 0; #1;
        if (read_data1 !== 32'b0) $fatal(1, "$zero write protection failed");

        // Data Memory must keep different word addresses independent.
        @(negedge clk);
        address = 32'd0; write_data = 32'haaaaaaaa; mem_write_en = 1;
        @(posedge clk); #1;
        @(negedge clk);
        address = 32'd4; write_data = 32'hbbbbbbbb;
        @(posedge clk); #1; mem_write_en = 0;
        mem_read_en = 1;
        address = 32'd0; #1;
        if (read_data !== 32'haaaaaaaa)
            $fatal(1, "Data Memory address 0 was overwritten");
        address = 32'd4; #1;
        if (read_data !== 32'hbbbbbbbb)
            $fatal(1, "Data Memory address 4 read failed");

        $display("PASS: edge-case unit checks passed.");
        $finish;
    end
endmodule
