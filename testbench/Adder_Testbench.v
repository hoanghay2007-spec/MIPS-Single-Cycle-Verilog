`timescale 1ns/1ps

// Testbench: Adder_Testbench
// Mục tiêu: Kiểm thử bộ cộng 32-bit cho phép tính PC + 4, cộng offset nhánh
//           dương/âm (bù 2) và trường hợp biên wraparound 32-bit.
module Adder_Testbench;

    reg  [31:0] a;
    reg  [31:0] b;
    wire [31:0] sum;

    integer pass_count;
    integer fail_count;

    // Kết nối module Adder cần kiểm thử (DUT)
    Adder uut (
        .a   (a),
        .b   (b),
        .sum (sum)
    );

    // Task kiểm tra một phép cộng 32-bit
    task run_test;
        input [8*48-1:0] test_name;
        input [31:0]     test_a;
        input [31:0]     test_b;
        input [31:0]     expected_sum;
        begin
            a = test_a;
            b = test_b;
            #10;

            if (sum !== expected_sum) begin
                $display("FAIL: %0s | A=0x%08h B=0x%08h | Expected=0x%08h | Actual=0x%08h",
                         test_name, test_a, test_b, expected_sum, sum);
                fail_count = fail_count + 1;
            end else begin
                $display("PASS: %0s | 0x%08h + 0x%08h = 0x%08h",
                         test_name, test_a, test_b, sum);
                pass_count = pass_count + 1;
            end
        end
    endtask

    initial begin
        pass_count = 0;
        fail_count = 0;
        a          = 32'h00000000;
        b          = 32'h00000000;

        $display("==============================================");
        $display("            ADDER TESTBENCH START");
        $display("==============================================");

        // Phép tính PC + 4
        run_test("PC + 4 from 0x00000000",   32'h00000000, 32'd4,        32'h00000004);
        run_test("PC + 4 from 0x00000004",   32'h00000004, 32'd4,        32'h00000008);
        run_test("PC + 4 from 0x00001000",   32'h00001000, 32'd4,        32'h00001004);

        // Phép tính địa chỉ nhánh tiến và nhánh lùi (bù 2)
        run_test("Branch forward (+8)",      32'h00001004, 32'h00000008, 32'h0000100C);
        run_test("Branch backward (-8)",     32'h00001004, 32'hFFFFFFF8, 32'h00000FFC);
        run_test("Branch backward (-12)",    32'h00000010, 32'hFFFFFFF4, 32'h00000004);

        // Trường hợp số 0 và trường hợp biên 32-bit
        run_test("Zero + Zero",              32'h00000000, 32'h00000000, 32'h00000000);
        run_test("Add zero identity",        32'h12345678, 32'h00000000, 32'h12345678);
        run_test("PC wraparound 0xFFFFFFFC", 32'hFFFFFFFC, 32'd4,        32'h00000000);
        run_test("32-bit wraparound",        32'hFFFFFFFF, 32'd1,        32'h00000000);
        run_test("Signed boundary carry",    32'h7FFFFFFF, 32'd1,        32'h80000000);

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
