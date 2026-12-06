`timescale 1ns/1ps

module Data_Memory_Testbench;
    reg clk, mem_read, mem_write;
    reg [31:0] address, write_data;
    wire [31:0] read_data;

    Data_Memory dut (
        .clk(clk),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .address(address),
        .write_data(write_data),
        .read_data(read_data)
    );

    initial begin
        clk = 0;
        address = 32'd4;
        write_data = 32'd25;
        mem_write = 1;
        mem_read = 0;

        #5 clk = 1;       // Cạnh lên: ghi 25 vào memory[1]
        #1;
        mem_write = 0;
        mem_read = 1;     // Giữ địa chỉ 4 để đọc lại cùng ô
        #1;

        if (read_data === 32'd25)
            $display("PASS: address 4 contains 25");
        else
            $display("FAIL: expected 25, got %0d", read_data);
                clk = 0;
        mem_read = 0;
        mem_write = 1;
        address = 32'd8;
        write_data = 32'd42;
        #5 clk = 1;       // Ghi 42 vào memory[2]
        #1;

        mem_write = 0;
        mem_read = 1;
        #1;
        if (read_data === 32'd42)
            $display("PASS: address 8 contains 42");
        else
            $display("FAIL: address 8 expected 42, got %0d", read_data);

        address = 32'd4;  // Quay lại ô đã ghi ở ca đầu
        #1;
        if (read_data === 32'd25)
            $display("PASS: address 4 still contains 25");
        else
            $display("FAIL: address 4 expected 25, got %0d", read_data);
                clk = 0;
        mem_read = 0;
        mem_write = 1;
        address = 32'd5;
        write_data = 32'd99;
        #5 clk = 1;       // Thử ghi 99 tại địa chỉ lệch hàng
        #1;

        mem_write = 0;
        mem_read = 1;
        #1;
        if (read_data === 32'd0)
            $display("PASS: unaligned read at address 5 returns 0");
        else
            $display("FAIL: address 5 expected 0, got %0d", read_data);

        address = 32'd4;
        #1;
        if (read_data === 32'd25)
            $display("PASS: unaligned write leaves address 4 unchanged");
        else
            $display("FAIL: address 4 expected 25, got %0d", read_data);
                clk = 0;
        address = 32'd4;
        write_data = 32'd99;
        mem_write = 0;    // Khóa ghi dù địa chỉ hợp lệ
        mem_read = 1;

        #5 clk = 1;
        #1;
        if (read_data === 32'd25)
            $display("PASS: mem_write=0, address 4 still contains 25");
        else
            $display("FAIL: address 4 expected 25, got %0d", read_data);
                clk = 0;
        mem_read = 0;
        mem_write = 1;
        address = 32'h000003FC;    // Word cuối: memory[255]
        write_data = 32'd77;
        #5 clk = 1;
        #1;

        mem_write = 0;
        mem_read = 1;
        #1;
        if (read_data === 32'd77)
            $display("PASS: last word contains 77");
        else
            $display("FAIL: last word expected 77, got %0d", read_data);

        address = 32'h00000400;    // Ngay ngoài vùng nhớ
        #1;
        if (read_data === 32'd0)
            $display("PASS: read at address 0x400 returns 0");
        else
            $display("FAIL: address 0x400 expected 0, got %0d", read_data);
                clk = 0;
        mem_read = 0;
        mem_write = 1;
        address = 32'h00000404;    // Ngoài vùng, cùng word_index với địa chỉ 4
        write_data = 32'd99;
        #5 clk = 1;
        #1;

        mem_write = 0;
        mem_read = 1;
        address = 32'd4;           // Kiểm tra ô hợp lệ vẫn giữ 25
        #1;
        if (read_data === 32'd25)
            $display("PASS: out-of-range write leaves address 4 unchanged");
        else
            $display("FAIL: address 4 expected 25, got %0d", read_data);
                mem_write = 0;
        mem_read = 1;
        address = 32'd12;    // memory[3] chưa từng được ghi
        #1;

        if (read_data === 32'hxxxxxxxx)
            $display("PASS: unwritten word at address 12 is unknown");
        else
            $display("FAIL: expected unknown word, got %h", read_data);

        $finish;
    end
endmodule