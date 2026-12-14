`timescale 1ns/1ps

// Testbench: PC_Testbench
// Mục tiêu: Kiểm thử module PC với reset đồng bộ mức cao, cập nhật tuần tự
//           PC + 4, cập nhật địa chỉ nhánh và trường hợp biên 32-bit.
module PC_Testbench;

    reg         clk;
    reg         reset;
    reg  [31:0] next_pc;
    wire [31:0] pc_out;

    integer pass_count;
    integer fail_count;

    // Kết nối module PC cần kiểm thử (DUT)
    PC uut (
        .clk     (clk),
        .reset   (reset),
        .next_pc (next_pc),
        .pc_out  (pc_out)
    );

    // Tạo xung clock chu kỳ 10ns (T = 10ns, duty cycle 50%)
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Task kiểm tra tự động dùng !== để phát hiện cả giá trị X/Z
    task check_pc;
        input [8*48-1:0] test_name;
        input [31:0]     expected_pc;
        begin
            if (pc_out !== expected_pc) begin
                $display("FAIL: %0s | Expected = 0x%08h | Actual = 0x%08h",
                         test_name, expected_pc, pc_out);
                fail_count = fail_count + 1;
            end else begin
                $display("PASS: %0s | pc_out = 0x%08h",
                         test_name, pc_out);
                pass_count = pass_count + 1;
            end
        end
    endtask

    initial begin
        pass_count = 0;
        fail_count = 0;
        reset      = 1'b1;
        next_pc    = 32'h00000000;

        $display("==============================================");
        $display("            PC TESTBENCH START");
        $display("==============================================");

        // TEST 1: Reset ban đầu đưa PC về 0x00000000 dù next_pc khác 0
        @(negedge clk);
        reset   = 1'b1;
        next_pc = 32'h00000020;
        @(posedge clk);
        #1;
        check_pc("Initial reset -> 0x00000000", 32'h00000000);

        // TEST 2: Cập nhật tuần tự PC + 4 -> 0x00000004
        @(negedge clk);
        reset   = 1'b0;
        next_pc = 32'h00000004;
        @(posedge clk);
        #1;
        check_pc("Sequential update -> 0x00000004", 32'h00000004);

        // TEST 3: Cập nhật tuần tự PC + 4 -> 0x00000008
        @(negedge clk);
        next_pc = 32'h00000008;
        @(posedge clk);
        #1;
        check_pc("Sequential update -> 0x00000008", 32'h00000008);

        // TEST 4: Cập nhật địa chỉ nhánh tiến -> 0x0000100C
        @(negedge clk);
        next_pc = 32'h0000100C;
        @(posedge clk);
        #1;
        check_pc("Forward branch target -> 0x0000100C", 32'h0000100C);

        // TEST 5: Cập nhật địa chỉ nhánh lùi -> 0x00000FFC
        @(negedge clk);
        next_pc = 32'h00000FFC;
        @(posedge clk);
        #1;
        check_pc("Backward branch target -> 0x00000FFC", 32'h00000FFC);

        // TEST 6: Xác minh reset đồng bộ (chưa thay đổi trước cạnh lên clock)
        @(negedge clk);
        reset   = 1'b1;
        next_pc = 32'h00000010;
        #1;
        check_pc("Synchronous reset holds before posedge", 32'h00000FFC);

        // TEST 7: Reset đồng bộ có hiệu lực đúng tại cạnh lên clock
        @(posedge clk);
        #1;
        check_pc("Synchronous reset takes effect at posedge", 32'h00000000);

        // TEST 8: Nhả reset và cập nhật tiếp ở địa chỉ biên cao
        @(negedge clk);
        reset   = 1'b0;
        next_pc = 32'hFFFFFFFC;
        @(posedge clk);
        #1;
        check_pc("Boundary high address -> 0xFFFFFFFC", 32'hFFFFFFFC);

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
