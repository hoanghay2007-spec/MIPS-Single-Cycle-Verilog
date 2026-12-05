`timescale 1ns/1ps

// Module: PC (Program Counter)
// Người phụ trách: Chanh (Thành viên D)
// Chức năng: Lưu trữ địa chỉ lệnh hiện tại (32-bit) và cập nhật sang next_pc
//            tại cạnh lên xung clock; reset đồng bộ mức cao (synchronous active-high).
module PC #(
    parameter DATA_WIDTH = 32,
    parameter RESET_ADDR = 32'h00000000
)(
    input                       clk,
    input                       reset,
    input      [DATA_WIDTH-1:0] next_pc,
    output reg [DATA_WIDTH-1:0] pc_out
);

    // Khởi tạo giá trị ban đầu cho mô phỏng trước cạnh clock đầu tiên
    initial begin
        pc_out = RESET_ADDR;
    end

    // Cập nhật PC đồng bộ tại cạnh lên của xung clock
    always @(posedge clk) begin
        if (reset) begin
            pc_out <= RESET_ADDR;
        end else begin
            pc_out <= next_pc;
        end
    end

endmodule
