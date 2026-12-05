// TODO: Hiện thực theo quy ước trong docs/module_interface.md

`timescale 1ns / 1ps

module MIPS_Top(
    input  wire        clk,
    input  wire        reset,
    output wire [31:0] pc_current,
    output wire [31:0] instruction
);

    // =========================================================================
    // 1. Khai bao cac day tin hieu noi bo (Datapath & Control wires)
    // =========================================================================
    // PC & Branch
    wire [31:0] pc_plus4;
    wire [31:0] branch_target;
    wire [31:0] pc_next;
    wire        pc_src;

    // Instruction fields
    wire [5:0]  opcode    = instruction[31:26];
    wire [4:0]  rs        = instruction[25:21];
    wire [4:0]  rt        = instruction[20:16];
    wire [4:0]  rd        = instruction[15:11];
    wire [5:0]  funct     = instruction[5:0];
    wire [15:0] immediate = instruction[15:0];

    // Control signals
    wire        reg_dst;
    wire        alu_src;
    wire        mem_to_reg;
    wire        reg_write;
    wire        mem_read;
    wire        mem_write;
    wire        branch;
    wire [1:0]  alu_op;
    wire [3:0]  alu_control;

    // Register File & Sign Extend
    wire [4:0]  write_reg;
    wire [31:0] write_data;
    wire [31:0] read_data1;
    wire [31:0] read_data2;
    wire [31:0] sign_extended;

    // ALU & Data Memory
    wire [31:0] alu_operand_b;
    wire [31:0] alu_result;
    wire        zero;
    wire [31:0] mem_read_data;

    // =========================================================================
    // 2. Khoi tao va ket noi 10 module con theo docs/module_interface.md
    // =========================================================================

    // 2.1. Program Counter (PC)
    PC u_pc (
        .clk        (clk),
        .reset      (reset),
        .pc_next    (pc_next),
        .pc_current (pc_current)
    );

    // 2.2. Adder tinh PC + 4
    Adder u_pc_adder (
        .input_a (pc_current),
        .input_b (32'd4),
        .sum     (pc_plus4)
    );

    // 2.3. Instruction Memory
    Instruction_Memory u_imem (
        .address     (pc_current),
        .instruction (instruction)
    );

    // 2.4. Main Control Unit
    Control_Unit u_control (
        .opcode     (opcode),
        .reg_dst    (reg_dst),
        .alu_src    (alu_src),
        .mem_to_reg (mem_to_reg),
        .reg_write  (reg_write),
        .mem_read   (mem_read),
        .mem_write  (mem_write),
        .branch     (branch),
        .alu_op     (alu_op)
    );

    // 2.5. Sign Extend (16-bit -> 32-bit)
    Sign_Extend u_sign_ext (
        .immediate     (immediate),
        .sign_extended (sign_extended)
    );

    // MUX 1: Chon thanh ghi dich (reg_dst = 1 -> rd, reg_dst = 0 -> rt)
    assign write_reg = reg_dst ? rd : rt;

    // 2.6. Register File
    Register_File u_regfile (
        .clk        (clk),
        .reset      (reset),
        .reg_write  (reg_write),
        .read_reg1  (rs),
        .read_reg2  (rt),
        .write_reg  (write_reg),
        .write_data (write_data),
        .read_data1 (read_data1),
        .read_data2 (read_data2)
    );

    // 2.7. ALU Control
    ALU_Control u_alu_ctrl (
        .alu_op      (alu_op),
        .funct       (funct),
        .alu_control (alu_control)
    );

    // MUX 2: Chon toan hang B cho ALU (alu_src = 1 -> sign_extended, 0 -> read_data2)
    assign alu_operand_b = alu_src ? sign_extended : read_data2;

    // 2.8. ALU
    ALU u_alu (
        .operand_a   (read_data1),
        .operand_b   (alu_operand_b),
        .alu_control (alu_control),
        .alu_result  (alu_result),
        .zero        (zero)
    );

    // 2.9. Branch Unit
    Branch_Unit u_branch (
        .branch        (branch),
        .zero          (zero),
        .pc_plus4      (pc_plus4),
        .sign_extended (sign_extended),
        .pc_src        (pc_src),
        .branch_target (branch_target)
    );

    // MUX 3: Chon PC tiep theo (pc_src = 1 -> branch_target, 0 -> pc_plus4)
    assign pc_next = pc_src ? branch_target : pc_plus4;

    // 2.10. Data Memory
    Data_Memory u_dmem (
        .clk        (clk),
        .mem_read   (mem_read),
        .mem_write  (mem_write),
        .address    (alu_result),
        .write_data (read_data2),
        .read_data  (mem_read_data)
    );

    // MUX 4: Chon du lieu ghi nguoc ve Register File (mem_to_reg = 1 -> mem_read_data, 0 -> alu_result)
    assign write_data = mem_to_reg ? mem_read_data : alu_result;

endmodule
