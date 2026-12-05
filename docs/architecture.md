# Kiến trúc MIPS 32-bit Single-Cycle

## 1. Phạm vi hiện thực

Bộ xử lý chỉ hiện thực ADD, SUB, AND, OR, SLT, LW, SW và BEQ. J-type chỉ được trình bày ở phần lý thuyết.

## 2. Nguyên lý thời gian của Single-Cycle

IF, ID, EX, MEM và WB là năm giai đoạn logic khi xử lý lệnh. Tất cả diễn ra trong một chu kỳ clock, không phải năm chu kỳ clock riêng biệt.

## 3. Tổng quan Datapath

1. PC cung cấp địa chỉ lệnh.
2. Instruction Memory xuất lệnh 32-bit.
3. Control Unit giải mã opcode.
4. Register File đọc hai thanh ghi `rs` và `rt`.
5. Sign_Extend mở rộng dấu immediate 16-bit thành 32-bit.
6. ALU thực hiện phép toán số học, logic, tính địa chỉ hoặc so sánh BEQ.
7. Data Memory xử lý lệnh LW/SW.
8. MUX Writeback chọn kết quả ALU hoặc dữ liệu đọc từ bộ nhớ.
9. Mạch chọn PC quyết định sử dụng `PC+4` hay địa chỉ đích nhánh.

## 4. Xử lý rẽ nhánh

`pc_plus4 = PC + 4`

`branch_target = pc_plus4 + (extended_immediate << 2)`

`branch_taken = branch AND zero`

## 5. Trách nhiệm tích hợp

`MIPS_Top` có nhiệm vụ khởi tạo các module và kết nối tín hiệu. Không viết lại logic bên trong đã được giao cho từng module.
