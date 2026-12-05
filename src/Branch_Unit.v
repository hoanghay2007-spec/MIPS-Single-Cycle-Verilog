`timescale 1ns/1ps

// Module: Branch_Unit
// Người phụ trách: Chanh (Thành viên D)
// Chức năng: Quyết định rẽ nhánh BEQ và tính địa chỉ đích nhánh.
// Quy ước thống nhất:
//   - branch_taken  = branch & zero (dùng tín hiệu zero từ ALU, không tự so sánh thanh ghi).
//   - branch_target = pc_plus4 + (extended_immediate << 2).
module Branch_Unit #(
    parameter DATA_WIDTH = 32
)(
    input  [DATA_WIDTH-1:0] pc_plus4,
    input  [DATA_WIDTH-1:0] extended_immediate,
    input                   branch,
    input                   zero,
    output                  branch_taken,
    output [DATA_WIDTH-1:0] branch_target
);

    wire [DATA_WIDTH-1:0] shifted_offset;

    // Dịch trái 2 bit (tương đương nhân 4 byte) để đổi word offset thành byte offset
    assign shifted_offset = {extended_immediate[DATA_WIDTH-3:0], 2'b00};

    // Chỉ rẽ nhánh khi lệnh là BEQ (branch=1) và hai thanh ghi bằng nhau (zero=1)
    assign branch_taken = branch & zero;

    // Tính địa chỉ đích nhánh dựa trên PC + 4 (không phải PC hiện tại)
    assign branch_target = pc_plus4 + shifted_offset;

endmodule
