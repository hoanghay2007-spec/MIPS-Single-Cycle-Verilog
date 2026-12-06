`timescale 1ns/1ps

module Control_Testbench;

    reg  [5:0] opcode;
    wire       reg_dst;
    wire       alu_src;
    wire       mem_to_reg;
    wire       reg_write;
    wire       mem_read;
    wire       mem_write;
    wire       branch;
    wire [1:0] alu_op;

    integer pass_count;
    integer fail_count;

    Control_Unit uut (
        .opcode     (opcode),
        .reg_dst    (reg_dst),
        .alu_src    (alu_src),
        .mem_to_reg (mem_to_reg),
        .reg_write  (reg_write),
        .mem_read   (mem_read),
        .mem_write  (mem_write),
        .branch     (branch),
        .alu_op     (alu_op)
    );

    task run_test;
        input [5:0]      test_opcode;
        input            exp_reg_dst;
        input            exp_alu_src;
        input            exp_mem_to_reg;
        input            exp_reg_write;
        input            exp_mem_read;
        input            exp_mem_write;
        input            exp_branch;
        input [1:0]      exp_alu_op;
        input [8*40-1:0] test_name;
        reg   [8:0]      actual_vec;
        reg   [8:0]      expected_vec;

        begin
            opcode = test_opcode;
            #10;

            actual_vec   = {reg_dst, alu_src, mem_to_reg, reg_write, mem_read, mem_write, branch, alu_op};
            expected_vec = {exp_reg_dst, exp_alu_src, exp_mem_to_reg, exp_reg_write, exp_mem_read, exp_mem_write, exp_branch, exp_alu_op};

            if (actual_vec !== expected_vec) begin
                $display(
                    "FAIL: %0s | opcode=%b | exp={rd=%b as=%b m2r=%b rw=%b mr=%b mw=%b br=%b op=%b} | got={rd=%b as=%b m2r=%b rw=%b mr=%b mw=%b br=%b op=%b}",
                    test_name, test_opcode,
                    exp_reg_dst, exp_alu_src, exp_mem_to_reg, exp_reg_write, exp_mem_read, exp_mem_write, exp_branch, exp_alu_op,
                    reg_dst, alu_src, mem_to_reg, reg_write, mem_read, mem_write, branch, alu_op
                );
                fail_count = fail_count + 1;
            end
            else begin
                $display(
                    "PASS: %0s | opcode=%b | rw=%b mr=%b mw=%b br=%b alu_op=%b",
                    test_name, test_opcode,
                    reg_write, mem_read, mem_write, branch, alu_op
                );
                pass_count = pass_count + 1;
            end
        end
    endtask

    initial begin
`ifdef DUMP_VCD
        $dumpfile("simulation/control_unit.vcd");
        $dumpvars(0, Control_Testbench);
`endif

        opcode     = 6'b000000;
        pass_count = 0;
        fail_count = 0;

        $display("==============================================");
        $display("        CONTROL UNIT TESTBENCH START");
        $display("==============================================");

        // Supported instruction classes
        run_test(6'b000000, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 2'b10, "R-type");
        run_test(6'b100011, 1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0, 1'b0, 2'b00, "LW");
        run_test(6'b101011, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 2'b00, "SW");
        run_test(6'b000100, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 2'b01, "BEQ");

        // Unsupported opcodes must disable writes and branch cleanly
        run_test(6'b000010, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b00, "Unsupported J");
        run_test(6'b000011, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b00, "Unsupported JAL");
        run_test(6'b001000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b00, "Unsupported ADDI");
        run_test(6'b111111, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b00, "Unsupported 111111");
        run_test(6'bxxxxxx, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b00, "Unknown opcode X");

        // Transition checks: ensure no previous state/latch leaks into unsupported opcode
        run_test(6'b100011, 1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0, 1'b0, 2'b00, "LW before invalid");
        run_test(6'b010101, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b00, "Invalid after LW");

        $display("==============================================");
        $display("             TEST SUMMARY");
        $display("==============================================");
        $display("TOTAL: %0d", pass_count + fail_count);
        $display("PASS : %0d", pass_count);
        $display("FAIL : %0d", fail_count);

        if (fail_count == 0)
            $display("RESULT: ALL TESTS PASSED");
        else
            $display("RESULT: SOME TESTS FAILED");

        $display("==============================================");

        $finish;
    end

endmodule
