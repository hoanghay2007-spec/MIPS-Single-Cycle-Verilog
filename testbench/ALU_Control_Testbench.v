
`timescale 1ns/1ps

module ALU_Control_Testbench;

    // Khai báo tín hiệu kết nối với ALU_Control.
    reg  [1:0] alu_op;
    reg  [5:0] funct;
    wire [3:0] alu_control;

    // Biến thống kê số test PASS và FAIL.
    integer pass_count;
    integer fail_count;

    // Khởi tạo module cần kiểm thử.
    ALU_Control uut (
        .alu_op(alu_op),
        .funct(funct),
        .alu_control(alu_control)
    );

    // Task thực hiện một test case.
    // So sánh bằng !== để phát hiện cả giá trị X/Z.
    task run_test;
        input [1:0] test_alu_op;
        input [5:0] test_funct;
        input [3:0] expected_control;
        input [8*40-1:0] test_name;

        begin
            // Đưa dữ liệu đầu vào cho module.
            alu_op = test_alu_op;
            funct  = test_funct;

            // Chờ mạch tổ hợp ổn định.
            #10;

            // So sánh kết quả thực tế với kết quả mong đợi.
            if (alu_control !== expected_control) begin
                $display(
                    "FAIL: %0s | ALUOp=%b Funct=%b | Expected=%b Actual=%b",
                    test_name, test_alu_op, test_funct,
                    expected_control, alu_control
                );
                fail_count = fail_count + 1;
            end
            else begin
                $display(
                    "PASS: %0s | ALUOp=%b Funct=%b | ALU_Control=%b",
                    test_name, test_alu_op, test_funct,
                    alu_control
                );
                pass_count = pass_count + 1;
            end
        end
    endtask

    // Mô hình tham chiếu độc lập theo docs/control_signals.md Mục 3.
    function [3:0] spec_alu_ctrl;
        input [1:0] op_in;
        input [5:0] fn_in;
        begin
            if (op_in === 2'b00)
                spec_alu_ctrl = 4'b0000;
            else if (op_in === 2'b01)
                spec_alu_ctrl = 4'b0001;
            else if (op_in === 2'b10) begin
                if (fn_in === 6'b100000)      spec_alu_ctrl = 4'b0000;
                else if (fn_in === 6'b100010) spec_alu_ctrl = 4'b0001;
                else if (fn_in === 6'b100100) spec_alu_ctrl = 4'b0010;
                else if (fn_in === 6'b100101) spec_alu_ctrl = 4'b0011;
                else if (fn_in === 6'b101010) spec_alu_ctrl = 4'b0100;
                else                          spec_alu_ctrl = 4'b1111;
            end
            else
                spec_alu_ctrl = 4'b1111;
        end
    endfunction

    task check_exhaustive_256;
        integer op_i;
        integer fn_i;
        reg [1:0] test_op;
        reg [5:0] test_fn;
        reg [3:0] exp_ctrl;
        begin
            for (op_i = 0; op_i < 4; op_i = op_i + 1) begin
                for (fn_i = 0; fn_i < 64; fn_i = fn_i + 1) begin
                    test_op = op_i[1:0];
                    test_fn = fn_i[5:0];
                    alu_op = test_op;
                    funct  = test_fn;
                    #10;
                    exp_ctrl = spec_alu_ctrl(test_op, test_fn);

                    if (alu_control !== exp_ctrl) begin
                        $display("FAIL EXHAUSTIVE: ALUOp=%b Funct=%b | Exp=%b Got=%b",
                            test_op, test_fn, exp_ctrl, alu_control);
                        fail_count = fail_count + 1;
                    end
                    else begin
                        pass_count = pass_count + 1;
                    end
                end
            end
            $display("INFO: Completed exhaustive 256 (alu_op, funct) combination sweep.");
        end
    endtask

    initial begin
`ifdef DUMP_VCD
        $dumpfile("simulation/alu_control.vcd");
        $dumpvars(0, ALU_Control_Testbench);
`endif
        // Khởi tạo khác test đầu để bảo đảm sự kiện chuyển tiếp và chờ #1 ổn định.
        alu_op     = 2'b11;
        funct      = 6'b000000;
        pass_count = 0;
        fail_count = 0;
        #1;

        $display("==============================================");
        $display("       ALU CONTROL TESTBENCH START");
        $display("==============================================");

        // TEST 1: ALUOp = 00 phải chọn ADD.
        run_test(2'b00, 6'b100010, 4'b0000, "LW/SW -> ADD");

        // TEST 2: ALUOp = 01 phải chọn SUB.
        run_test(2'b01, 6'b100000, 4'b0001, "BEQ -> SUB");

        // TEST 3: R-type ADD.
        run_test(2'b10, 6'b100000, 4'b0000, "R-type ADD");

        // TEST 4: R-type SUB.
        run_test(2'b10, 6'b100010, 4'b0001, "R-type SUB");

        // TEST 5: R-type AND.
        run_test(2'b10, 6'b100100, 4'b0010, "R-type AND");

        // TEST 6: R-type OR.
        run_test(2'b10, 6'b100101, 4'b0011, "R-type OR");

        // TEST 7: R-type SLT.
        run_test(2'b10, 6'b101010, 4'b0100, "R-type SLT");

        // TEST 8: Funct không được hỗ trợ.
        run_test(2'b10, 6'b000000, 4'b1111, "Invalid R-type funct");

        // TEST 9: ALUOp không được hỗ trợ.
        run_test(2'b11, 6'b100000, 4'b1111, "Invalid ALUOp");

        // TEST 10: Kiểm tra không phụ thuộc funct khi ALUOp = 00.
        run_test(2'b00, 6'b111111, 4'b0000, "ALUOp 00 ignores funct");

        // TEST 11: Kiểm tra không phụ thuộc funct khi ALUOp = 01.
        run_test(2'b01, 6'b111111, 4'b0001, "ALUOp 01 ignores funct");

        // TEST 12: Kiểm tra chuyển từ funct hợp lệ sang không hợp lệ.
        // Đảm bảo đầu ra không giữ lại mã phép toán trước đó.
        run_test(2'b10, 6'b100000, 4'b0000, "Valid funct before invalid");
        run_test(2'b10, 6'b111111, 4'b1111, "Invalid funct after valid");

        // TEST 13-20: Kiểm tra đầu vào 4 trạng thái X/Z và partial-X/partial-Z.
        run_test(2'bxx, 6'b100000, 4'b1111, "Unknown ALUOp X");
        run_test(2'b10, 6'bxxxxxx, 4'b1111, "R-type Unknown funct X");
        run_test(2'b10, 6'bzzzzzz, 4'b1111, "R-type High-Z funct Z");
        run_test(2'b1x, 6'b100000, 4'b1111, "Partial-X ALUOp 1x");
        run_test(2'b0x, 6'bxxxxxx, 4'b1111, "Partial-X ALUOp 0x");
        run_test(2'b1z, 6'b100000, 4'b1111, "Partial-Z ALUOp 1z");
        run_test(2'b10, 6'b10000x, 4'b1111, "R-type Partial-X funct");
        run_test(2'b10, 6'b10000z, 4'b1111, "R-type Partial-Z funct");

        // Duyệt vét cạn toàn bộ 256 tổ hợp (alu_op, funct).
        check_exhaustive_256;

        // In tổng kết.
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
