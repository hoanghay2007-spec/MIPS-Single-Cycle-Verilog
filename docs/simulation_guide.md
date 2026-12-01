# Hướng dẫn mô phỏng

## 1. Thống nhất công cụ mô phỏng

Tài liệu dự án đề xuất ModelSim hoặc QuestaSim. Nhóm phải chọn một công cụ và ghi lại các thông tin sau:
- Tên công cụ và phiên bản.
- Lệnh hoặc script biên dịch.
- Lệnh chạy mô phỏng.
- Lệnh xuất waveform hoặc công cụ xem waveform.
- Thư mục làm việc được sử dụng khi khởi tạo bộ nhớ.

Không để mỗi thành viên sử dụng một cấu hình mô phỏng khác nhau mà không ghi lại trong tài liệu.

## 2. Tổ chức mã nguồn và Testbench

Các file RTL nằm trong `src/`. Các Testbench nằm trong `testbench/`. File khởi tạo bộ nhớ nằm trong `program/`.

## 3. Các nội dung bắt buộc kiểm thử

### Kiểm thử từng module
- PC: reset and sequential/branch next address.
- Instruction Memory: address mapping and instruction output.
- Sign_Extend: positive, zero and negative immediate.
- Adder: normal and boundary addition.
- Branch Unit: taken/not-taken and negative offset.
- Register File: two reads, write enable, `$zero`.
- ALU: five operations, signed SLT and zero flag.
- Control Unit: all supported opcodes and unsupported opcode.
- ALU_Control: all supported funct values and invalid combinations.
- Data Memory: read/write, independent addresses and alignment.

### Kiểm thử toàn CPU
Chạy một chương trình kiểm thử đủ tám lệnh được hỗ trợ, sau đó kiểm tra kết quả thanh ghi, bộ nhớ và PC.

## 4. Lấy mẫu tín hiệu và tránh race condition

Với thao tác ghi đồng bộ, chỉ lấy mẫu trạng thái sau cạnh clock tác động và một khoảng trễ nhỏ trong Testbench, hoặc tại pha lấy mẫu tiếp theo. Tránh race condition với nonblocking assignment của DUT.

## 5. File khởi tạo bộ nhớ

Sử dụng đường dẫn tương đối từ thư mục làm việc của simulator. Không ghi cứng đường dẫn tuyệt đối phụ thuộc vào máy cá nhân. Trước khi sử dụng `$readmemh`, cần thống nhất và ghi rõ thư mục làm việc.
