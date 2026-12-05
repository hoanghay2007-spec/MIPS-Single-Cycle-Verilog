`timescale 1ns/1ps

// Module: Instruction_Memory
// Người phụ trách: Chanh (Thành viên D)
// Chức năng: Lưu trữ 256 lệnh (mỗi lệnh 32-bit) và đọc lệnh tổ hợp
//            (combinational read) theo địa chỉ byte từ PC.
// Quy ước an toàn:
//   - Dải địa chỉ hợp lệ: 0x00000000 .. 0x000003FC (address[31:10] == 22'b0).
//   - Địa chỉ phải căn chỉnh 4 byte (address[1:0] == 2'b00).
//   - Địa chỉ sai căn chỉnh hoặc ngoài phạm vi trả về 32'h00000000 (NOP an toàn).
module Instruction_Memory #(
    parameter DATA_WIDTH    = 32,
    parameter USE_INIT_FILE = 0,
    parameter INIT_FILE     = "program/instruction_memory.mem"
)(
    input  [DATA_WIDTH-1:0] address,
    output [DATA_WIDTH-1:0] instruction
);

    localparam MEM_DEPTH = 256;
    localparam NOP_INST  = 32'h00000000;

    // Mảng bộ nhớ gồm 256 word, mỗi word 32-bit
    reg [DATA_WIDTH-1:0] mem [0:MEM_DEPTH-1];

    integer i;
    initial begin
        // Khởi tạo toàn bộ bộ nhớ về NOP để tránh giá trị X khi mô phỏng
        for (i = 0; i < MEM_DEPTH; i = i + 1) begin
            mem[i] = NOP_INST;
        end

        // Nạp chương trình từ file hex khi bật USE_INIT_FILE = 1
        if (USE_INIT_FILE) begin
            $readmemh(INIT_FILE, mem);
        end
    end

    // Kiểm tra căn chỉnh 4 byte, giới hạn 256 words và trích xuất chỉ số word
    wire       is_word_aligned;
    wire       is_in_range;
    wire [7:0] word_index;

    assign is_word_aligned = (address[1:0] == 2'b00);
    assign is_in_range     = (address[31:10] == 22'b0);
    assign word_index      = address[9:2];

    // Đọc lệnh tổ hợp (combinational)
    assign instruction = (is_word_aligned && is_in_range) ? mem[word_index] : NOP_INST;

endmodule
