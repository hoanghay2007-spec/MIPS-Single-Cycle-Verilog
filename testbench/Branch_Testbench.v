`timescale 1ns/1ps

// Testbench: Branch_Testbench
// Mục tiêu: Kiểm thử đủ 4 tổ hợp (branch, zero), địa chỉ nhánh tiến,
//           địa chỉ nhánh lùi (offset âm) và giá trị biên offset 16-bit.
module Branch_Testbench;

    reg  [31:0] pc_plus4;
    reg  [31:0] extended_immediate;
    reg         branch;
    reg         zero;
    wire        branch_taken;
    wire [31:0] branch_target;

    integer pass_count;
    integer fail_count;

    // Kết nối module Branch_Unit cần kiểm thử (DUT)
    Branch_Unit uut (
        .pc_plus4           (pc_plus4),
        .extended_immediate (extended_immediate),
        .branch             (branch),
        .zero               (zero),
        .branch_taken       (branch_taken),
        .branch_target      (branch_target)
    );

    // Task kiểm tra đồng thời branch_taken và branch_target
    task run_test;
        input [8*48-1:0] test_name;
        input [31:0]     test_pc_plus4;
        input [31:0]     test_ext_imm;
        input            test_branch;
        input            test_zero;
        input            expected_taken;
        input [31:0]     expected_target;
        begin
            pc_plus4           = test_pc_plus4;
            extended_immediate = test_ext_imm;
            branch             = test_branch;
            zero               = test_zero;
            #10;

            if ((branch_taken !== expected_taken) ||
                (branch_target !== expected_target)) begin
                $display("FAIL: %0s", test_name);
                $display("  Expected taken=%b, target=0x%08h",
                         expected_taken, expected_target);
                $display("  Actual   taken=%b, target=0x%08h",
                         branch_taken, branch_target);
                fail_count = fail_count + 1;
            end else begin
                $display("PASS: %0s | taken=%b | target=0x%08h",
                         test_name, branch_taken, branch_target);
                pass_count = pass_count + 1;
            end
        end
    endtask

    initial begin
        pass_count         = 0;
        fail_count         = 0;
        pc_plus4           = 32'h00000000;
        extended_immediate = 32'h00000000;
        branch             = 1'b0;
        zero               = 1'b0;

        $display("==============================================");
        $display("         BRANCH UNIT TESTBENCH START");
        $display("==============================================");

        // TEST 1..4: Bảng chân trị đủ 4 tổ hợp (branch, zero) với ví dụ Phần 7.3
        // PC = 0x1000 -> PC+4 = 0x1004, Imm = +2 -> branch_target = 0x100C
        run_test("BEQ Taken forward (PC=0x1000, Imm=+2)",
                 32'h00001004, 32'h00000002, 1'b1, 1'b1, 1'b1, 32'h0000100C);

        run_test("BEQ Not Taken (branch=1, zero=0)",
                 32'h00001004, 32'h00000002, 1'b1, 1'b0, 1'b0, 32'h0000100C);

        run_test("Non-BEQ with ALU zero=1 (branch=0, zero=1)",
                 32'h00001004, 32'h00000002, 1'b0, 1'b1, 1'b0, 32'h0000100C);

        run_test("Non-BEQ normal (branch=0, zero=0)",
                 32'h00001004, 32'h00000002, 1'b0, 1'b0, 1'b0, 32'h0000100C);

        // TEST 5: Nhánh lùi (ví dụ Phần 7.3: PC = 0x1000 -> PC+4 = 0x1004, Imm = -2 -> 0x0FFC)
        run_test("BEQ Taken backward (PC=0x1000, Imm=-2)",
                 32'h00001004, 32'hFFFFFFFE, 1'b1, 1'b1, 1'b1, 32'h00000FFC);

        // TEST 6: Nhánh lùi nhưng Not Taken (zero = 0)
        run_test("BEQ Not Taken backward (Imm=-2)",
                 32'h00001004, 32'hFFFFFFFE, 1'b1, 1'b0, 1'b0, 32'h00000FFC);

        // TEST 7: Nhánh vòng lặp lùi 3 lệnh (PC=0x0C -> PC+4=0x10, Imm=-3 -> 0x04)
        run_test("Loop backward (PC=0x0C, Imm=-3 -> 0x04)",
                 32'h00000010, 32'hFFFFFFFD, 1'b1, 1'b1, 1'b1, 32'h00000004);

        // TEST 8: Offset bằng 0 (nhảy tới chính PC + 4)
        run_test("Zero offset (Imm=0)",
                 32'h00000014, 32'h00000000, 1'b1, 1'b1, 1'b1, 32'h00000014);

        // TEST 9: Biên offset dương lớn nhất 16-bit (+32767 -> +0x1FFFC)
        run_test("Max positive 16-bit offset (+32767)",
                 32'h00000004, 32'h00007FFF, 1'b1, 1'b1, 1'b1, 32'h00020000);

        // TEST 10: Biên offset âm nhỏ nhất 16-bit (-32768 -> -0x20000)
        run_test("Min negative 16-bit offset (-32768)",
                 32'h00020004, 32'hFFFF8000, 1'b1, 1'b1, 1'b1, 32'h00000004);

        // Tổng kết kết quả kiểm thử
        $display("==============================================");
        $display("                 TEST SUMMARY");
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
