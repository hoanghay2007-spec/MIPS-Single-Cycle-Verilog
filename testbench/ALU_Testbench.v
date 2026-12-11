`timescale 1ns/1ps

// Testbench dùng để kiểm tra module ALU.
// Testbench không phải phần cứng của bộ xử lý, chỉ phục vụ mô phỏng.
module ALU_Testbench;

    // --------------------------------------------------
    // 1. Khai báo tín hiệu đầu vào của ALU
    // --------------------------------------------------

    // Dùng reg vì các tín hiệu này được gán giá trị trong khối initial/task.
    reg  [31:0] a;
    reg  [31:0] b;
    reg  [3:0]  alu_control;

    // --------------------------------------------------
    // 2. Khai báo tín hiệu đầu ra của ALU
    // --------------------------------------------------

    // Dùng wire vì các tín hiệu này được module ALU điều khiển.
    wire [31:0] alu_result;
    wire zero;

    // Hai biến đếm số lượng test thành công và thất bại.
    integer pass_count;
    integer fail_count;

    // --------------------------------------------------
    // 3. Kết nối module ALU cần kiểm thử (DUT)
    // --------------------------------------------------

    // uut = Unit Under Test, tức module đang được kiểm tra.
    // Các cổng được kết nối theo tên để tránh nhầm thứ tự tín hiệu.
    ALU uut (
        .a(a),
        .b(b),
        .alu_control(alu_control),
        .alu_result(alu_result),
        .zero(zero)
    );

    // --------------------------------------------------
    // 4. Định nghĩa task kiểm tra một phép toán
    // --------------------------------------------------

    // Task giúp tái sử dụng cùng một quy trình kiểm tra
    // cho nhiều bộ dữ liệu đầu vào khác nhau.
    task run_test;

        // Tên test tối đa 48 ký tự ASCII (48 byte = 384 bit).
        input [8*48-1:0] test_name;

        // Hai toán hạng đầu vào của ALU.
        input [31:0] test_a;
        input [31:0] test_b;

        // Mã điều khiển lựa chọn phép toán.
        input [3:0] test_control;

        // Kết quả ALU được kỳ vọng.
        input [31:0] expected_result;

        begin
            // Gán dữ liệu kiểm thử vào các đầu vào của ALU.
            // Dùng blocking assignment để cập nhật ngay trong task.
            a = test_a;
            b = test_b;
            alu_control = test_control;

            // Chờ 10 ns để mạch tổ hợp ổn định trước khi kiểm tra.
            #10;

            // Kiểm tra đồng thời hai đầu ra:
            // 1. alu_result phải bằng kết quả kỳ vọng.
            // 2. zero phải bằng 1 nếu kết quả kỳ vọng bằng 0.
            //
            // Dùng !== thay vì != để phát hiện cả giá trị X hoặc Z.
            if ((alu_result !== expected_result) ||
                (zero !== (expected_result == 32'b0))) begin

                // Nếu một trong hai đầu ra sai, test thất bại.
                $display("FAIL: %0s", test_name);
                $display("  Expected result = %h", expected_result);
                $display("  Actual result   = %h", alu_result);
                $display("  Expected zero   = %b",
                         (expected_result == 32'b0));
                $display("  Actual zero     = %b", zero);

                fail_count = fail_count + 1;
            end
            else begin
                // Nếu cả hai đầu ra đều đúng, test thành công.
                $display("PASS: %0s", test_name);

                pass_count = pass_count + 1;
            end
        end
    endtask

    // --------------------------------------------------
    // 5. Khởi tạo và thực hiện các trường hợp kiểm thử
    // --------------------------------------------------

    initial begin

        // Khởi tạo bộ đếm trước khi chạy test.
        pass_count = 0;
        fail_count = 0;

        $display("==================================");
        $display("       ALU TESTBENCH START        ");
        $display("==================================");

        // TEST 1: ADD thông thường.
        // 5 + 3 = 8.
        run_test("ADD normal",
                 32'd5, 32'd3, 4'b0000, 32'd8);

        // TEST 2: ADD vượt giới hạn 32 bit.
        // 0xFFFFFFFF + 1 = 0x1_00000000.
        // ALU chỉ giữ lại 32 bit thấp nên kết quả bằng 0.
        run_test("ADD wraparound",
                 32'hFFFFFFFF, 32'd1, 4'b0000, 32'h00000000);

        // TEST 3: SUB thông thường.
        // 9 - 4 = 5.
        run_test("SUB normal",
                 32'd9, 32'd4, 4'b0001, 32'd5);

        // TEST 4: SUB hai toán hạng bằng nhau.
        // 10 - 10 = 0, do đó zero phải bằng 1.
        run_test("SUB equal",
                 32'd10, 32'd10, 4'b0001, 32'd0);

        // TEST 5: AND theo từng bit.
        // F0F0 AND 0FF0 = 00F0.
        run_test("AND",
                 32'h0000F0F0, 32'h00000FF0,
                 4'b0010, 32'h000000F0);

        // TEST 6: OR theo từng bit.
        // F000 OR 00F0 = F0F0.
        run_test("OR",
                 32'h0000F000, 32'h000000F0,
                 4'b0011, 32'h0000F0F0);

        // TEST 7: SLT với số âm nhỏ hơn số dương.
        // -1 < 1 là đúng, kết quả phải bằng 1.
        run_test("SLT negative less than positive",
                 32'hFFFFFFFF, 32'd1,
                 4'b0100, 32'd1);

        // TEST 8: SLT với số dương không nhỏ hơn số âm.
        // 1 < -1 là sai, kết quả phải bằng 0.
        run_test("SLT positive less than negative",
                 32'd1, 32'hFFFFFFFF,
                 4'b0100, 32'd0);

        // TEST 9: SLT kiểm tra giới hạn số nguyên có dấu 32 bit.
        // -2147483648 < 2147483647 là đúng.
        run_test("SLT signed boundary",
                 32'h80000000, 32'h7FFFFFFF,
                 4'b0100, 32'd1);

        // TEST 10: Mã điều khiển không được hỗ trợ.
        // Theo thiết kế ALU, default trả về 0.
        // Vì kết quả bằng 0 nên zero phải bằng 1.
        run_test("Invalid control",
                 32'd5, 32'd3, 4'b1111, 32'd0);

                // TEST 11: SUB cho kết quả âm.
        // 5 - 9 = -4.
        // Biểu diễn 32-bit two's complement của -4 là 0xFFFFFFFC.
        // Kết quả khác 0 nên zero phải bằng 0.
        run_test("SUB negative result",
                 32'd5, 32'd9,
                 4'b0001, 32'hFFFFFFFC);

        // TEST 12: SLT với hai toán hạng bằng nhau.
        // 7 < 7 là sai, do đó kết quả phải bằng 0.
        // Kiểm tra điều kiện so sánh nghiêm ngặt (<), không phải (<=).
        run_test("SLT equal operands",
                 32'd7, 32'd7,
                 4'b0100, 32'd0);

        // TEST 13: SLT với hai số âm.
        // 0x80000000 = -2147483648.
        // 0xFFFFFFFF = -1.
        // -2147483648 < -1 là đúng, kết quả phải bằng 1.
        run_test("SLT negative boundary",
                 32'h80000000, 32'hFFFFFFFF,
                 4'b0100, 32'd1);

        // TEST 14: AND cho kết quả bằng 0.
        // FFFFFFFF AND 00000000 = 00000000.
        // Kiểm tra zero phải bằng 1 kể cả khi ALU không thực hiện SUB.
        run_test("AND zero result",
                 32'hFFFFFFFF, 32'h00000000,
                 4'b0010, 32'd0);

        // TEST 15: OR hai toán hạng bằng 0.
        // 00000000 OR 00000000 = 00000000.
        // zero phải bằng 1.
        run_test("OR zero result",
                 32'h00000000, 32'h00000000,
                 4'b0011, 32'd0);

        // TEST 16: ADD hai toán hạng có bit-pattern FFFFFFFF.
        // FFFFFFFF + FFFFFFFF = 1FFFFFFFE.
        // ALU giữ 32 bit thấp nên kết quả là FFFFFFFE.
        run_test("ADD two negative bit patterns",
                 32'hFFFFFFFF, 32'hFFFFFFFF,
                 4'b0000, 32'hFFFFFFFE);
                 
        // --------------------------------------------------
        // 6. Tổng kết kết quả kiểm thử
        // --------------------------------------------------

        $display("==================================");
        $display("             SUMMARY              ");
        $display("PASS: %0d", pass_count);
        $display("FAIL: %0d", fail_count);
        $display("==================================");

        // Kết thúc quá trình mô phỏng.
        if (fail_count != 0) $fatal(1, "ALU testbench failed: %0d failure(s)", fail_count);
        $finish;
    end

endmodule
