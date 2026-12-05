`timescale 1ns/1ps

// Module: Sign_Extend
// Người phụ trách: Chanh (Thành viên D)
// Chức năng: Mở rộng dấu hằng số immediate 16-bit (bù 2) lên 32-bit
//            bằng cách sao chép bit dấu immediate[15] vào 16 bit cao [31:16].
module Sign_Extend #(
    parameter IN_WIDTH  = 16,
    parameter OUT_WIDTH = 32
)(
    input  [IN_WIDTH-1:0]  immediate,
    output [OUT_WIDTH-1:0] extended_immediate
);

    assign extended_immediate = {{(OUT_WIDTH - IN_WIDTH){immediate[IN_WIDTH-1]}}, immediate};

endmodule
