`timescale 1ns/1ps

module Register_File_Testbench;
    reg clk, reset, reg_write;
    reg [4:0] read_reg1, read_reg2, write_reg;
    reg [31:0] write_data;

    wire [31:0] read_data1, read_data2;
    Register_File dut (
        .clk(clk),
        .reset(reset),
        .reg_write(reg_write),
        .read_reg1(read_reg1),
        .read_reg2(read_reg2),
        .write_reg(write_reg),
        .write_data(write_data),
        .read_data1(read_data1),
        .read_data2(read_data2)
    );
    initial begin
        clk       = 0;
        reset     = 0;
        reg_write = 1;
        write_reg = 5'd1;     // Chọn R1 để ghi
        write_data = 32'd10;  // Giá trị cần ghi là 10
        read_reg1 = 5'd1;     // Quan sát R1 qua cổng đọc thứ nhất
        read_reg2 = 5'd0;

        #5 clk = 1;           // Tại 5 ns: tạo cạnh lên để ghi
        #1;                   // Chờ giá trị đọc ổn định

        if (read_data1 === 32'd10)
            $display("PASS: R1 = %0d", read_data1);
        else
            $display("FAIL: expected 10, got %0d", read_data1);                           

        clk = 0;
        write_reg = 5'd2;
        write_data = 32'd20;
        read_reg1 = 5'd1;
        read_reg2 = 5'd2;

        #5 clk = 1;
        #1;

        if ((read_data1 === 32'd10) && (read_data2 === 32'd20))
            $display("PASS: R1 = %0d, R2 = %0d", read_data1, read_data2);
        else
            $display("FAIL: R1 = %0d, R2 = %0d", read_data1, read_data2); 
            clk = 0;
        reg_write = 1;
        write_reg = 5'd0;       // Chọn R0 làm đích ghi
        write_data = 32'd99;    // Thử ghi 99 vào R0
        read_reg1 = 5'd0;       // Chọn R0 ở cả hai cổng đọc
        read_reg2 = 5'd0;

        #5 clk = 1;
        #1;

        if ((read_data1 === 32'd0) && (read_data2 === 32'd0))
            $display("PASS: R0 = 0 on both read ports");
        else
            $display("FAIL: R0 port1 = %0d, port2 = %0d", read_data1, read_data2);
                clk = 0;
        reg_write = 0;          // Tắt quyền ghi
        write_reg = 5'd1;       // Chọn R1
        write_data = 32'd99;    // Dữ liệu muốn ghi
        read_reg1 = 5'd1;       // Quan sát R1

        #5 clk = 1;
        #1;

        if (read_data1 === 32'd10)
            $display("PASS: reg_write=0, R1 remains 10");
        else
            $display("FAIL: expected R1=10, got %0d", read_data1);
         $finish;
    end
endmodule