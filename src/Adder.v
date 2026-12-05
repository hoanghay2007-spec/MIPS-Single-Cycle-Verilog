`timescale 1ns/1ps

// Module: Adder
// Người phụ trách: Chanh (Thành viên D)
// Chức năng: Bộ cộng tổ hợp 32-bit dùng cho phép tính PC + 4
//            và phép tính địa chỉ nhánh PC + 4 + (SignExt(Imm) << 2).
module Adder #(
    parameter DATA_WIDTH = 32
)(
    input  [DATA_WIDTH-1:0] a,
    input  [DATA_WIDTH-1:0] b,
    output [DATA_WIDTH-1:0] sum
);

    assign sum = a + b;

endmodule
