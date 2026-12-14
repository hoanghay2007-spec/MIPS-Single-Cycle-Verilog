`timescale 1ns/1ps
module Register_File_Testbench;
    reg clk = 0;
    always #5 clk = ~clk;
    reg reset, reg_write;
    reg [4:0] read_reg1, read_reg2, write_reg;
    reg [31:0] write_data;
    wire [31:0] read_data1, read_data2;

    Register_File dut(
        .clk(clk), .reset(reset), .reg_write(reg_write),
        .read_reg1(read_reg1), .read_reg2(read_reg2),
        .write_reg(write_reg), .write_data(write_data),
        .read_data1(read_data1), .read_data2(read_data2)
    );

    initial begin
        reset=1; reg_write=0; read_reg1=0; read_reg2=0;
        write_reg=0; write_data=0;
        @(posedge clk); #1; reset=0;
        if (read_data1 !== 0 || read_data2 !== 0)
            $fatal(1,"$zero read/reset failed");

        @(negedge clk); reg_write=1; write_reg=5; write_data=32'h12345678;
        @(posedge clk); #1;
        @(negedge clk); write_reg=6; write_data=32'h87654321;
        @(posedge clk); #1;
        reg_write=0; read_reg1=5; read_reg2=6; #1;
        if (read_data1 !== 32'h12345678 || read_data2 !== 32'h87654321)
            $fatal(1,"Two-port register read/write failed");

        @(negedge clk); write_reg=5; write_data=32'hffffffff; reg_write=0;
        @(posedge clk); #1; read_reg1=5; #1;
        if (read_data1 !== 32'h12345678) $fatal(1,"RegWrite=0 did not block write");

        @(negedge clk); reg_write=1; write_reg=0; write_data=32'hffffffff;
        @(posedge clk); #1; read_reg1=0; read_reg2=0; #1;
        if (read_data1 !== 0 || read_data2 !== 0) $fatal(1,"$zero write protection failed");

        // Re-assert synchronous reset after non-zero registers contain data.
        @(negedge clk); reg_write=0; reset=1;
        @(posedge clk); #1;
        reset=0; read_reg1=5; read_reg2=6; #1;
        if (read_data1 !== 0 || read_data2 !== 0)
            $fatal(1,"Re-reset did not clear previously written registers");
        if (dut.registers[5] !== 0 || dut.registers[6] !== 0)
            $fatal(1,"Re-reset did not clear register array state");

        $display("PASS: Register_File_Testbench (including re-reset after writes)");
        $finish;
    end
endmodule
