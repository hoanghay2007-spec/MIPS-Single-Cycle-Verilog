`timescale 1ns/1ps
module ALU(
    input  [31:0] a,             // Toán hạng thứ nhất, rộng 32 bit
    input  [31:0] b,             // Toán hạng thứ hai, rộng 32 bit
    input  [3:0]  alu_control,   // Mã điều khiển lựa chọn phép toán
    output reg [31:0] alu_result,// Kết quả phép toán, rộng 32 bit
    output zero                  // Cờ báo kết quả bằng 0
);

    // Combinational Logic
    always @(*) begin  // khối xử lý được tính nào khi có đầu vào nào thay đổi 
        // Gia tri mac dinh an toan
        alu_result = 32'b0;

        case (alu_control) // chọn phép toán tương ứng với alu_control

            4'b0000: begin
                // ADD
                alu_result = a + b;
            end

            4'b0001: begin
                // SUB
                alu_result = a - b;
            end

            4'b0010: begin
                // AND
                alu_result = a & b;
            end

            4'b0011: begin
                // OR
                alu_result = a | b;
            end

            4'b0100: begin
                // SLT: Signed comparison
                if ($signed(a) < $signed(b))
                    alu_result = 32'd1;
                else
                    alu_result = 32'd0;
            end

            default: begin
                // Ma dieu khien khong hop le
                alu_result = 32'b0;
            end

        endcase
    end

    // Zero flag
    assign zero = (alu_result == 32'b0); // để xác định xem phép toán có tự = 0 ko 

endmodule
