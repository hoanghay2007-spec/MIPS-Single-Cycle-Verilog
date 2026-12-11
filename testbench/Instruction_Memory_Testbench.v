`timescale 1ns/1ps

// Testbench: Instruction_Memory_Testbench
// Mục tiêu: Kiểm thử đọc tổ hợp 256 words x 32-bit, ánh xạ word address[9:2],
//           ô nhớ cuối 0x000003FC, địa chỉ sai căn chỉnh và chống aliasing ngoài biên.
module Instruction_Memory_Testbench;

    reg  [31:0] address;
    wire [31:0] instruction;

    integer pass_count;
    integer fail_count;

    // Kết nối module Instruction_Memory cần kiểm thử (DUT)
    Instruction_Memory uut (
        .address     (address),
        .instruction (instruction)
    );

    // Task kiểm tra một địa chỉ đọc lệnh
    task run_test;
        input [8*48-1:0] test_name;
        input [31:0]     test_addr;
        input [31:0]     expected_inst;
        begin
            address = test_addr;
            #10;

            if (instruction !== expected_inst) begin
                $display("FAIL: %0s | Addr=0x%08h | Expected=0x%08h | Actual=0x%08h",
                         test_name, test_addr, expected_inst, instruction);
                fail_count = fail_count + 1;
            end else begin
                $display("PASS: %0s | Addr=0x%08h | Inst=0x%08h",
                         test_name, test_addr, instruction);
                pass_count = pass_count + 1;
            end
        end
    endtask

    initial begin
        pass_count = 0;
        fail_count = 0;
        address    = 32'h00000000;

        // Chờ khởi tạo bộ nhớ của DUT hoàn tất trước khi ghi dữ liệu kiểm thử.
        #1;
        // Nạp mã lệnh MIPS chuẩn vào bộ nhớ để kiểm thử độc lập
        uut.memory[0]   = 32'h012A4020; // 0x00000000: add $t0, $t1, $t2
        uut.memory[1]   = 32'h8D280004; // 0x00000004: lw  $t0, 4($t1)
        uut.memory[2]   = 32'hAD280008; // 0x00000008: sw  $t0, 8($t1)
        uut.memory[3]   = 32'h11090002; // 0x0000000C: beq $t0, $t1, +2
        uut.memory[4]   = 32'h012A582A; // 0x00000010: slt $t3, $t1, $t2
        uut.memory[255] = 32'h014B4822; // 0x000003FC: sub $t1, $t2, $t3 (ô nhớ cuối)

        $display("==============================================");
        $display("     INSTRUCTION MEMORY TESTBENCH START");
        $display("==============================================");

        // Các trường hợp địa chỉ hợp lệ (word-aligned, trong phạm vi 256 words)
        run_test("Read word 0 (ADD)",           32'h00000000, 32'h012A4020);
        run_test("Read word 1 (LW)",            32'h00000004, 32'h8D280004);
        run_test("Read word 2 (SW)",            32'h00000008, 32'hAD280008);
        run_test("Read word 3 (BEQ)",           32'h0000000C, 32'h11090002);
        run_test("Read word 4 (SLT)",           32'h00000010, 32'h012A582A);
        run_test("Read last word 255 (0x03FC)", 32'h000003FC, 32'h014B4822);

        // Ô nhớ hợp lệ chưa nạp lệnh phải trả về NOP (0x00000000), không trả về X
        run_test("Read uninitialized word 64",  32'h00000100, 32'h00000000);

        // Địa chỉ không căn chỉnh 4 byte -> trả về NOP an toàn
        run_test("Unaligned addr 0x00000001",   32'h00000001, 32'h00000000);
        run_test("Unaligned addr 0x00000002",   32'h00000002, 32'h00000000);
        run_test("Unaligned addr 0x00000003",   32'h00000003, 32'h00000000);
        run_test("Unaligned addr 0x00000006",   32'h00000006, 32'h00000000);

        // Địa chỉ vượt quá 256 words / bit cao khác 0 -> chống aliasing, trả về NOP
        run_test("Out-of-range addr 0x00000400", 32'h00000400, 32'h00000000);
        run_test("High-bit alias 0x00010004",    32'h00010004, 32'h00000000);
        run_test("High-bit alias 0xFFFFFC00",    32'hFFFFFC00, 32'h00000000);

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
