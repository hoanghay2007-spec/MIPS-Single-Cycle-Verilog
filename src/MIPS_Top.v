`timescale 1ns/1ps
module MIPS_Top(input wire clk,input wire reset,output wire [31:0] pc_out,output wire [31:0] instruction);
wire [31:0] pc_plus4,branch_target,next_pc; wire branch_taken;
wire [5:0] opcode=instruction[31:26]; wire [4:0] rs=instruction[25:21],rt=instruction[20:16],rd=instruction[15:11]; wire [5:0] funct=instruction[5:0]; wire [15:0] immediate=instruction[15:0];
wire reg_dst,alu_src,mem_to_reg,reg_write,mem_read,mem_write,branch; wire [1:0] alu_op; wire [3:0] alu_control;
wire [4:0] write_reg; wire [31:0] read_data1,read_data2,extended_immediate,alu_operand_b,alu_result,mem_read_data,write_data; wire zero;
wire supported_r_funct;
wire effective_reg_write;
assign supported_r_funct = (funct==6'b100000) || (funct==6'b100010) ||
                           (funct==6'b100100) || (funct==6'b100101) ||
                           (funct==6'b101010);
assign effective_reg_write = reg_write && ((opcode!=6'b000000) || supported_r_funct);
PC u_pc(.clk(clk),.reset(reset),.next_pc(next_pc),.pc_out(pc_out));
Adder u_pc_adder(.a(pc_out),.b(32'd4),.sum(pc_plus4));
Instruction_Memory u_imem(.address(pc_out),.instruction(instruction));
Control_Unit u_control(.opcode(opcode),.reg_dst(reg_dst),.alu_src(alu_src),.mem_to_reg(mem_to_reg),.reg_write(reg_write),.mem_read(mem_read),.mem_write(mem_write),.branch(branch),.alu_op(alu_op));
Sign_Extend u_sign_extend(.immediate(immediate),.extended_immediate(extended_immediate));
assign write_reg=reg_dst?rd:rt;
Register_File u_regfile(.clk(clk),.reset(reset),.reg_write(effective_reg_write),.read_reg1(rs),.read_reg2(rt),.write_reg(write_reg),.write_data(write_data),.read_data1(read_data1),.read_data2(read_data2));
ALU_Control u_alu_control(.alu_op(alu_op),.funct(funct),.alu_control(alu_control));
assign alu_operand_b=alu_src?extended_immediate:read_data2;
ALU u_alu(.a(read_data1),.b(alu_operand_b),.alu_control(alu_control),.alu_result(alu_result),.zero(zero));
Branch_Unit u_branch(.branch(branch),.zero(zero),.pc_plus4(pc_plus4),.extended_immediate(extended_immediate),.branch_taken(branch_taken),.branch_target(branch_target));
assign next_pc=branch_taken?branch_target:pc_plus4;
Data_Memory u_dmem(.clk(clk),.mem_read(mem_read),.mem_write(mem_write),.address(alu_result),.write_data(read_data2),.read_data(mem_read_data));
assign write_data=mem_to_reg?mem_read_data:alu_result;
endmodule
