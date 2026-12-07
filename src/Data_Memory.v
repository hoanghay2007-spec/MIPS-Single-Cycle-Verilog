`timescale 1ns/1ps
module Data_Memory(input wire clk,input wire mem_read,input wire mem_write,input wire [31:0] address,input wire [31:0] write_data,output wire [31:0] read_data);
reg [31:0] memory[0:255]; wire valid_address; wire [7:0] word_index; integer i;
initial begin for(i=0;i<256;i=i+1) memory[i]=0; $readmemh("program/data_memory.mem",memory,0,3); end
assign valid_address=(address[31:10]==22'b0)&&(address[1:0]==2'b00);
assign word_index=address[9:2];
assign read_data=(mem_read && valid_address)?memory[word_index]:32'b0;
always @(posedge clk) if(mem_write && valid_address) memory[word_index]<=write_data;
endmodule
