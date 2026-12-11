`timescale 1ns/1ps
module Data_Memory_Testbench;
    reg clk = 0;
    always #5 clk = ~clk;
    reg mem_read, mem_write;
    reg [31:0] address, write_data;
    wire [31:0] read_data;
    Data_Memory dut(
        .clk(clk), .mem_read(mem_read), .mem_write(mem_write),
        .address(address), .write_data(write_data), .read_data(read_data)
    );
    initial begin
        mem_read=0; mem_write=0; address=0; write_data=0;
        #1;
        @(negedge clk); mem_write=1; address=0; write_data=32'haaaaaaaa;
        @(posedge clk); #1;
        @(negedge clk); address=4; write_data=32'hbbbbbbbb;
        @(posedge clk); #1;
        mem_write=0; mem_read=1; address=0; #1;
        if (read_data !== 32'haaaaaaaa) $fatal(1,"Data word 0 failed");
        address=4; #1;
        if (read_data !== 32'hbbbbbbbb) $fatal(1,"Data word 1 failed");

        @(negedge clk); mem_read=0; mem_write=1; address=2; write_data=32'hdeadbeef;
        @(posedge clk); #1;
        mem_write=0; mem_read=1; address=0; #1;
        if (read_data !== 32'haaaaaaaa) $fatal(1,"Unaligned write modified valid word");

        address=1020; #1;
        if (read_data !== 0) $fatal(1,"Unwritten final word should initialize to zero");
        @(negedge clk); mem_read=0; mem_write=1; address=1020; write_data=32'h12345678;
        @(posedge clk); #1;
        mem_write=0; mem_read=1; address=1020; #1;
        if (read_data !== 32'h12345678) $fatal(1,"Last valid word access failed");

        address=1024; #1;
        if (read_data !== 0) $fatal(1,"Out-of-range read should return zero");
        $display("PASS: Data_Memory_Testbench");
        $finish;
    end
endmodule
