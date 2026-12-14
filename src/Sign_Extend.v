`timescale 1ns/1ps
module Sign_Extend(input wire [15:0] immediate,output wire [31:0] extended_immediate);
assign extended_immediate={{16{immediate[15]}},immediate};
endmodule
