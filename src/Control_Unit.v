`timescale 1ns/1ps

module Control_Unit(
    input  wire [5:0] opcode,
    output reg        reg_dst,
    output reg        alu_src,
    output reg        mem_to_reg,
    output reg        reg_write,
    output reg        mem_read,
    output reg        mem_write,
    output reg        branch,
    output reg  [1:0] alu_op
);

    localparam [5:0] OP_RTYPE = 6'b000000;
    localparam [5:0] OP_BEQ   = 6'b000100;
    localparam [5:0] OP_LW    = 6'b100011;
    localparam [5:0] OP_SW    = 6'b101011;

    always @(*) begin
        // Giá trị mặc định an toàn trước khi giải mã: tắt mọi tín hiệu ghi/nhánh, đưa alu_op về mức dự phòng 2'b11.
        reg_dst    = 1'b0;
        alu_src    = 1'b0;
        mem_to_reg = 1'b0;
        reg_write  = 1'b0;
        mem_read   = 1'b0;
        mem_write  = 1'b0;
        branch     = 1'b0;
        alu_op     = 2'b11;

        case (opcode)
            OP_RTYPE: begin
                reg_dst    = 1'b1;
                alu_src    = 1'b0;
                mem_to_reg = 1'b0;
                reg_write  = 1'b1;
                mem_read   = 1'b0;
                mem_write  = 1'b0;
                branch     = 1'b0;
                alu_op     = 2'b10;
            end

            OP_LW: begin
                reg_dst    = 1'b0;
                alu_src    = 1'b1;
                mem_to_reg = 1'b1;
                reg_write  = 1'b1;
                mem_read   = 1'b1;
                mem_write  = 1'b0;
                branch     = 1'b0;
                alu_op     = 2'b00;
            end

            OP_SW: begin
                // reg_dst và mem_to_reg là trạng thái don't-care về kiến trúc; gán 0 để tránh lan truyền X.
                reg_dst    = 1'b0;
                alu_src    = 1'b1;
                mem_to_reg = 1'b0;
                reg_write  = 1'b0;
                mem_read   = 1'b0;
                mem_write  = 1'b1;
                branch     = 1'b0;
                alu_op     = 2'b00;
            end

            OP_BEQ: begin
                // reg_dst và mem_to_reg là trạng thái don't-care về kiến trúc; gán 0 để tránh lan truyền X.
                reg_dst    = 1'b0;
                alu_src    = 1'b0;
                mem_to_reg = 1'b0;
                reg_write  = 1'b0;
                mem_read   = 1'b0;
                mem_write  = 1'b0;
                branch     = 1'b1;
                alu_op     = 2'b01;
            end

            default: begin
                // Opcode không hỗ trợ giữ nguyên mặc định an toàn (tắt ghi/nhánh, alu_op = 2'b11).
                alu_op     = 2'b11;
            end
        endcase
    end

endmodule
