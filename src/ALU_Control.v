`timescale 1ns/1ps

module ALU_Control(
    input  wire [1:0] alu_op,      // Mã điều khiển nhận từ Control Unit
    input  wire [5:0] funct,       // Trường funct lấy từ lệnh R-type
    output reg  [3:0] alu_control  // Mã phép toán gửi đến ALU
);

    // Giải mã tổ hợp: đầu ra thay đổi ngay khi alu_op hoặc funct thay đổi.
    always @(*) begin

        // Giá trị mặc định an toàn.
        // Mã 1111 không thuộc 5 phép toán ALU đã quy ước.
        // Việc gán mặc định cũng tránh suy luận latch.
        alu_control = 4'b1111;

        case (alu_op)

            // ALUOp = 00: nhóm lệnh LW/SW, ALU thực hiện ADD.
            // Không cần xét funct trong trường hợp này.
            2'b00: begin
                alu_control = 4'b0000;
            end

            // ALUOp = 01: lệnh BEQ, ALU thực hiện SUB.
            // Không cần xét funct trong trường hợp này.
            2'b01: begin
                alu_control = 4'b0001;
            end

            // ALUOp = 10: lệnh R-type, giải mã theo funct.
            2'b10: begin
                case (funct)

                    // ADD: funct = 100000
                    6'b100000: alu_control = 4'b0000;

                    // SUB: funct = 100010
                    6'b100010: alu_control = 4'b0001;

                    // AND: funct = 100100
                    6'b100100: alu_control = 4'b0010;

                    // OR: funct = 100101
                    6'b100101: alu_control = 4'b0011;

                    // SLT: funct = 101010
                    6'b101010: alu_control = 4'b0100;

                    // Funct không hỗ trợ: giữ mã mặc định 1111.
                    default: alu_control = 4'b1111;

                endcase
            end

            // ALUOp = 11: không được định nghĩa trong phạm vi bài.
            default: begin
                alu_control = 4'b1111;
            end

        endcase
    end

endmodule
