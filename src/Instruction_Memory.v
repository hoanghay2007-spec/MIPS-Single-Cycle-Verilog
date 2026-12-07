`timescale 1ns/1ps
module Instruction_Memory(input wire [31:0] address,output wire [31:0] instruction);
reg [31:0] memory[0:255]; integer i;
initial begin for(i=0;i<256;i=i+1) memory[i]=32'h00000000; $readmemh("program/instruction_memory.mem",memory,0,10); end
assign instruction=((address[1:0]==2'b00)&&(address[31:10]==22'b0))?memory[address[9:2]]:32'h00000000;
endmodule
