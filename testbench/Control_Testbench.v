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
        reg              mismatch;
        reg              is_dontcare_rd_m2r;

        begin
            opcode = test_opcode;
            #10;

            actual_vec   = {reg_dst, alu_src, mem_to_reg, reg_write, mem_read, mem_write, branch, alu_op};
            expected_vec = {exp_reg_dst, exp_alu_src, exp_mem_to_reg, exp_reg_write, exp_mem_read, exp_mem_write, exp_branch, exp_alu_op};
            is_dontcare_rd_m2r = (test_opcode === 6'b101011) || (test_opcode === 6'b000100);

            if (is_dontcare_rd_m2r) begin
                mismatch = (reg_dst === 1'bx) || (reg_dst === 1'bz) ||
                           (mem_to_reg === 1'bx) || (mem_to_reg === 1'bz) ||
                           ({alu_src, reg_write, mem_read, mem_write, branch, alu_op} !==
                            {exp_alu_src, exp_reg_write, exp_mem_read, exp_mem_write, exp_branch, exp_alu_op});
            end
            else begin
                mismatch = (actual_vec !== expected_vec);
            end

            if (mismatch) begin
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
                    "PASS: %0s | opcode=%b | rd=%b as=%b m2r=%b rw=%b mr=%b mw=%b br=%b alu_op=%b",
                    test_name, test_opcode,
                    reg_dst, alu_src, mem_to_reg, reg_write, mem_read, mem_write, branch, alu_op
                );
                pass_count = pass_count + 1;
            end
        end
    endtask

        // So sánh don't-care: chỉ yêu cầu xác định (không X/Z) cho reg_dst/mem_to_reg khi SW/BEQ.
        task check_exhaustive_64;
            integer idx;
            reg [5:0] op;
            reg [8:0] exp_vec;
            reg       is_dontcare_rd_m2r;
            begin
                for (idx = 0; idx < 64; idx = idx + 1) begin
                    op = idx[5:0];
                    opcode = op;
                    #10;
                    is_dontcare_rd_m2r = (op == 6'b101011) || (op == 6'b000100);
                    case (op)
                        6'b000000: exp_vec = 9'b1_0_0_1_0_0_0_10; // R-type
                        6'b100011: exp_vec = 9'b0_1_1_1_1_0_0_00; // LW
                        6'b101011: exp_vec = 9'b0_1_0_0_0_1_0_00; // SW (rd/m2r don't-care, non-X)
                        6'b000100: exp_vec = 9'b0_0_0_0_0_0_1_01; // BEQ (rd/m2r don't-care, non-X)
                        default:   exp_vec = 9'b0_0_0_0_0_0_0_11; // Unsupported -> alu_op=11
                    endcase

                    if (is_dontcare_rd_m2r) begin
                        if (reg_dst === 1'bx || reg_dst === 1'bz ||
                            mem_to_reg === 1'bx || mem_to_reg === 1'bz ||
                            {alu_src, reg_write, mem_read, mem_write, branch, alu_op} !==
                            {exp_vec[7], exp_vec[5:0]}) begin
                            $display("FAIL EXHAUSTIVE: opcode=%b | got={rd=%b as=%b m2r=%b rw=%b mr=%b mw=%b br=%b op=%b}",
                                op, reg_dst, alu_src, mem_to_reg, reg_write, mem_read, mem_write, branch, alu_op);
                            fail_count = fail_count + 1;
                        end
                        else begin
                            pass_count = pass_count + 1;
                        end
                    end
                    else begin
                        if ({reg_dst, alu_src, mem_to_reg, reg_write, mem_read, mem_write, branch, alu_op} !== exp_vec) begin
                            $display("FAIL EXHAUSTIVE: opcode=%b | exp=%b | got=%b",
                                op, exp_vec, {reg_dst, alu_src, mem_to_reg, reg_write, mem_read, mem_write, branch, alu_op});
                            fail_count = fail_count + 1;
                        end
                        else begin
                            pass_count = pass_count + 1;
                        end
                    end
                end
                $display("INFO: Completed exhaustive 64-opcode sweep (4 supported + 20 unsupported Hamming-1 + 40 other invalid).");
            end
        endtask

    initial begin
`ifdef DUMP_VCD
        $dumpfile("simulation/control_unit.vcd");
        $dumpvars(0, Control_Testbench);
`endif

        opcode     = 6'b111111;
        pass_count = 0;
        fail_count = 0;
        #1;

        $display("==============================================");
        $display("        CONTROL UNIT TESTBENCH START");
        $display("==============================================");

        // Supported instruction classes (start with real transition from 111111 -> 000000)
        run_test(6'b000000, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 2'b10, "R-type");
        run_test(6'b100011, 1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0, 1'b0, 2'b00, "LW");
        run_test(6'b101011, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 2'b00, "SW");
        run_test(6'b000100, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 2'b01, "BEQ");

        // Unsupported opcodes and 4-state X/Z inputs must disable writes/branch and set alu_op=11
        run_test(6'b000010, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b11, "Unsupported J");
        run_test(6'b000011, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b11, "Unsupported JAL");
        run_test(6'b001000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b11, "Unsupported ADDI");
        run_test(6'b111111, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b11, "Unsupported 111111");
        run_test(6'bxxxxxx, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b11, "Unknown opcode X");
        run_test(6'bzzzzzz, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b11, "High-Z opcode Z");
        run_test(6'b00000x, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b11, "Partial-X opcode");

        // Transition checks: ensure no previous state/latch leaks into unsupported opcode or X/Z
        run_test(6'b100011, 1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0, 1'b0, 2'b00, "LW before invalid");
        run_test(6'b010101, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b11, "Invalid after LW");
        run_test(6'b000000, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 2'b10, "R-type before X");
        run_test(6'bxxxxxx, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b11, "Unknown X after R-type");

        // Exhaustive 64-opcode verification (kills partial bit-mask decoders)
        check_exhaustive_64;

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

        if (fail_count != 0) $fatal(1, "Module testbench failed: %0d failure(s)", fail_count);
        $finish;
    end

endmodule
