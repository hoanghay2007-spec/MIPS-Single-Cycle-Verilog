`timescale 1ns/1ps
module Branch_Unit(input wire branch,input wire zero,input wire [31:0] pc_plus4,input wire [31:0] extended_immediate,output wire branch_taken,output wire [31:0] branch_target);
assign branch_taken=branch & zero;
assign branch_target=pc_plus4+(extended_immediate<<2);
endmodule
