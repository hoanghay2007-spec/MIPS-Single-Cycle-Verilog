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
        // 00: no read and no write; output is defined as zero.
        if (read_data !== 0) $fatal(1,"mem_read=0, mem_write=0 must return zero");

        // 01: write-only; commit occurs at posedge, read output stays zero.
        @(negedge clk); mem_read=0; mem_write=1; address=0; write_data=32'haaaaaaaa;
        #1; if (read_data !== 0) $fatal(1,"Write-only mode must not expose read data");
        @(posedge clk); #1;
        if (dut.memory[0] !== 32'haaaaaaaa) $fatal(1,"Write-only mode failed to store data");

        // 10: read-only; data is combinational and no state changes.
        @(negedge clk); mem_read=1; mem_write=0; address=0;
        #1; if (read_data !== 32'haaaaaaaa) $fatal(1,"Read-only mode failed");
        @(posedge clk); #1;
        if (dut.memory[0] !== 32'haaaaaaaa) $fatal(1,"Read-only mode modified memory");

        // Store a second word for address mapping checks.
        @(negedge clk); mem_read=0; mem_write=1; address=4; write_data=32'hbbbbbbbb;
        @(posedge clk); #1;
        if (dut.memory[1] !== 32'hbbbbbbbb) $fatal(1,"Word 1 write failed");

        // 11: read and write asserted together. Combinational read shows old
        // data before the active edge; after the edge it reflects the new word.
        @(negedge clk); mem_read=1; mem_write=1; address=0; write_data=32'hcccccccc;
        #1; if (read_data !== 32'haaaaaaaa) $fatal(1,"Read/write mode must expose old data before posedge");
        @(posedge clk); #1;
        if (dut.memory[0] !== 32'hcccccccc) $fatal(1,"Read/write mode failed to commit write");
        if (read_data !== 32'hcccccccc) $fatal(1,"Read output did not reflect updated word after posedge");

        // Unaligned writes are ignored and unaligned reads return zero.
        @(negedge clk); mem_read=0; mem_write=1; address=2; write_data=32'hdeadbeef;
        @(posedge clk); #1;
        if (dut.memory[0] !== 32'hcccccccc) $fatal(1,"Unaligned write modified a valid word");
        mem_write=0; mem_read=1; #1;
        if (read_data !== 0) $fatal(1,"Unaligned read must return zero");

        // Last valid word and first out-of-range word.
        address=1020; #1;
        if (read_data !== 0) $fatal(1,"Unwritten final word should initialize to zero");
        @(negedge clk); mem_read=0; mem_write=1; address=1020; write_data=32'h12345678;
        @(posedge clk); #1;
        mem_write=0; mem_read=1; address=1020; #1;
        if (read_data !== 32'h12345678) $fatal(1,"Last valid word access failed");
        address=1024; #1;
        if (read_data !== 0) $fatal(1,"Out-of-range read should return zero");

        $display("PASS: Data_Memory_Testbench (all mem_read/mem_write combinations)");
        $finish;
    end
endmodule
