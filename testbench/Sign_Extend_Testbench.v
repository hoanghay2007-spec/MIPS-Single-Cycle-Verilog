`timescale 1ns/1ps

// Testbench: Sign_Extend_Testbench
// Mục tiêu: Kiểm thử mở rộng dấu từ 16-bit lên 32-bit với số dương, số 0,
//           số âm và các giá trị biên bù 2.
module Sign_Extend_Testbench;

    reg  [15:0] immediate;
    wire [31:0] extended_immediate;

    integer pass_count;
    integer fail_count;

    // Kết nối module Sign_Extend cần kiểm thử (DUT)
    Sign_Extend uut (
        .immediate          (immediate),
        .extended_immediate (extended_immediate)
    );

    // Task thực hiện một test case
    task run_test;
        input [8*48-1:0] test_name;
        input [15:0]     test_imm;
        input [31:0]     expected_ext;
        begin
            immediate = test_imm;
            #10;

            if (extended_immediate !== expected_ext) begin
                $display("FAIL: %0s | Imm=0x%04h | Expected=0x%08h | Actual=0x%08h",
                         test_name, test_imm, expected_ext, extended_immediate);
                fail_count = fail_count + 1;
            end else begin
                $display("PASS: %0s | Imm=0x%04h -> Ext=0x%08h",
                         test_name, test_imm, extended_immediate);
                pass_count = pass_count + 1;
            end
        end
    endtask

    initial begin
        pass_count = 0;
        fail_count = 0;
        immediate  = 16'h0000;

        $display("==============================================");
        $display("         SIGN EXTEND TESTBENCH START");
        $display("==============================================");

        // Các trường hợp số 0 và số dương (bit dấu = 0)
        run_test("Zero (0)",                    16'h0000, 32'h00000000);
        run_test("Positive (+1)",               16'h0001, 32'h00000001);
        run_test("Positive (+2)",               16'h0002, 32'h00000002);
        run_test("Max positive (+32767)",       16'h7FFF, 32'h00007FFF);
        run_test("Positive alternating 0x5555", 16'h5555, 32'h00005555);

        // Các trường hợp số âm (bit dấu = 1)
        run_test("Negative (-1)",               16'hFFFF, 32'hFFFFFFFF);
        run_test("Negative (-2)",               16'hFFFE, 32'hFFFFFFFE);
        run_test("Negative (-3)",               16'hFFFD, 32'hFFFFFFFD);
        run_test("Min negative (-32768)",       16'h8000, 32'hFFFF8000);
        run_test("Negative alternating 0xAAAA", 16'hAAAA, 32'hFFFFAAAA);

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
