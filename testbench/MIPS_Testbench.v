`timescale 1ns/1ps
module MIPS_Testbench;
reg clk,reset; wire [31:0] pc_out,instruction; integer cycles;
MIPS_Top dut(.clk(clk),.reset(reset),.pc_out(pc_out),.instruction(instruction));
initial begin clk=0; forever #5 clk=~clk; end
initial begin reset=1; cycles=0; @(posedge clk); #1; reset=0; repeat(8) begin @(posedge clk); #1; cycles=cycles+1; $display("cycle=%0d pc=%08h instruction=%08h",cycles,pc_out,instruction); end $finish; end
endmodule
