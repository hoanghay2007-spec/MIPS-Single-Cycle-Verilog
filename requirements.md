# Requirements

Repository này là project Verilog HDL, không có Python package dependency.

## Bắt buộc để build và test

- Git để clone và quản lý repository.
- Bash để chạy danh sách testbench trong CI hoặc lệnh trong hướng dẫn mô phỏng.
- Icarus Verilog 12.0, gồm cả `iverilog` và `vvp`.
- Ubuntu 24.04 nếu dùng đúng toolchain của CI.

CI pin package Icarus Verilog bằng:

```text
iverilog=12.0-2build2
```

CI cũng kiểm tra output của `iverilog -V` phải chứa `Icarus Verilog version 12.0`.

## Tùy chọn

- GTKWave để mở các file VCD được tạo bởi ba testbench tích hợp.
- Một simulator Verilog khác chỉ được dùng để kiểm tra tương thích bổ sung; kết quả chính thức của repository là Icarus Verilog 12.0.

## Quy tắc chạy

- Chạy build/test từ thư mục gốc repository.
- Không dùng đường dẫn tuyệt đối khi gọi `$readmemh`.
- Giữ `program/` làm thư mục chứa memory image.
- File build được tạo dưới `build/` và không được commit.
