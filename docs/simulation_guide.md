# Hướng dẫn mô phỏng

## 1. Công cụ mô phỏng

- CI sử dụng **Icarus Verilog 12.0** (`iverilog` và `vvp`) trên GitHub Actions.
- Workflow CI chạy trên GitHub-hosted runner `ubuntu-24.04`.
- CI pin package `iverilog=12.0-2build2` và kiểm tra `iverilog -V` phải chứa `Icarus Verilog version 12.0`.
- Khi mô phỏng cục bộ, có thể dùng Icarus Verilog, ModelSim hoặc QuestaSim; cần ghi lại tên và phiên bản công cụ đã sử dụng nếu khác môi trường CI.
- Luôn chạy lệnh từ thư mục gốc repository vì các file `$readmemh` dùng đường dẫn tương đối `program/...`.
- `MIPS_Testbench` xuất `build/mips_wave.vcd`.
- `MIPS_Addressing_Testbench` xuất `build/mips_addressing_wave.vcd`.
- `MIPS_SampleProgram_Testbench` xuất `build/mips_sample_program_wave.vcd`.
- CI lưu ba file thành các artifact riêng để dễ chọn đúng hình minh họa.

## 2. Yêu cầu và chuẩn bị

Xem [requirements.md](../requirements.md) để biết toolchain bắt buộc và tùy chọn.

Sau khi cài Icarus Verilog, có thể kiểm tra phiên bản:

```bash
iverilog -V
vvp -V
```

Luôn chạy từ thư mục gốc repository.

## 3. Mô phỏng một Testbench

Ví dụ chạy testbench tích hợp CPU:

```bash
mkdir -p build
iverilog -g2012 -Wall -s MIPS_Testbench -o build/mips_tb src/*.v testbench/MIPS_Testbench.v
vvp build/mips_tb
```

Chạy testbench tích hợp địa chỉ âm và nhánh lùi (đồng thời tạo waveform):

```bash
iverilog -g2012 -Wall -s MIPS_Addressing_Testbench -o build/addressing_tb src/*.v testbench/MIPS_Addressing_Testbench.v
vvp build/addressing_tb
```

Chạy chương trình mẫu được khôi phục từ branch `feature/integration`:

```bash
iverilog -g2012 -Wall -s MIPS_SampleProgram_Testbench -o build/sample_tb src/*.v testbench/MIPS_SampleProgram_Testbench.v
vvp build/sample_tb
```

Testbench này nạp `program/test_program.mem` và `program/data_init.mem` vào Instruction Memory và Data Memory sau reset, rồi kiểm tra 13 lệnh thực thi, kết quả thanh ghi/bộ nhớ và hai nhánh BEQ. Lệnh tại PC `0x30` được bỏ qua khi BEQ taken.

Nếu muốn mở waveform bằng GTKWave:

```bash
gtkwave build/mips_wave.vcd
# Hoặc:
gtkwave build/mips_addressing_wave.vcd
gtkwave build/mips_sample_program_wave.vcd
```

Waveform chỉ được tạo bởi testbench có gọi `$dumpfile` và `$dumpvars`. Ba testbench tích hợp hiện xuất waveform tương ứng với chương trình cơ bản, negative addressing/backward branch và chương trình mẫu.

## 4. Chạy toàn bộ Testbench

CI thực thi danh sách testbench trong `.github/workflows/verilog-ci.yml`. Có thể chạy tương đương từ thư mục gốc repository bằng Bash:

```bash
mkdir -p build
set -euo pipefail

testbenches=(
  PC_Testbench
  Adder_Testbench
  Sign_Extend_Testbench
  Branch_Testbench
  Instruction_Memory_Testbench
  Register_File_Testbench
  Data_Memory_Testbench
  Control_Testbench
  ALU_Control_Testbench
  ALU_Testbench
  Edge_Cases_Testbench
  MIPS_Testbench
  MIPS_Addressing_Testbench
  MIPS_SampleProgram_Testbench
)

for tb in "${testbenches[@]}"; do
  echo "===== COMPILE: ${tb} ====="
  iverilog -g2012 -Wall -s "${tb}" -o "build/${tb}" src/*.v "testbench/${tb}.v"
  echo "===== SIMULATE: ${tb} ====="
  vvp "build/${tb}"
done
```

Nếu một bước compile hoặc simulate thất bại, `set -e` sẽ dừng script tại testbench đó.

## 5. Tổ chức mã nguồn và Testbench

Các file RTL nằm trong `src/`. Các Testbench nằm trong `testbench/`. File khởi tạo bộ nhớ nằm trong `program/`.

Danh sách 14 testbench:

- `PC_Testbench`
- `Adder_Testbench`
- `Sign_Extend_Testbench`
- `Branch_Testbench`
- `Instruction_Memory_Testbench`
- `Register_File_Testbench`
- `Data_Memory_Testbench`
- `Control_Testbench`
- `ALU_Control_Testbench`
- `ALU_Testbench`
- `Edge_Cases_Testbench`
- `MIPS_Testbench`
- `MIPS_Addressing_Testbench`
- `MIPS_SampleProgram_Testbench`

## 6. Các nội dung bắt buộc kiểm thử

### Kiểm thử từng module

- PC: reset đồng bộ, cập nhật tuần tự, địa chỉ nhánh tiến/lùi và wraparound 32-bit.
- Instruction Memory: ánh xạ địa chỉ word, word cuối, vùng chưa khởi tạo, địa chỉ không căn chỉnh và vượt phạm vi.
- Sign_Extend: immediate dương, 0, âm và các giá trị biên 16-bit.
- Adder: PC + 4, offset nhánh dương/âm và wraparound 32-bit.
- Branch Unit: BEQ taken/not-taken, offset âm, offset 0 và biên immediate.
- Register File: hai cổng đọc, write enable, reset ban đầu và reset lại sau khi đã ghi dữ liệu vào các thanh ghi khác 0; bảo vệ thanh ghi `$zero`.
- ALU: ADD, SUB, AND, OR, SLT có dấu, zero flag và giá trị biên.
- Control Unit: opcode được hỗ trợ, opcode không hỗ trợ và các giá trị X/Z.
- ALU_Control: các funct được hỗ trợ và tổ hợp điều khiển không hợp lệ.
- Data Memory: đủ bốn tổ hợp `mem_read/mem_write` (00, 01, 10, 11), đọc/ghi, địa chỉ word-aligned, địa chỉ cuối và địa chỉ vượt phạm vi. Khi cả hai tín hiệu cùng bằng 1, read là combinational: trước cạnh lên quan sát dữ liệu cũ, sau cạnh lên quan sát dữ liệu mới vừa được ghi.

### Kiểm thử toàn CPU

- Kiểm tra 5 lệnh R-type: ADD, SUB, AND, OR và SLT.
- Kiểm tra SW và LW.
- Kiểm tra BEQ taken và not-taken.
- Kiểm tra PC, instruction và kết quả kiến trúc sau từng lệnh.
- Kiểm tra LW/SW với immediate âm.
- Kiểm tra BEQ nhánh lùi, gồm cả trường hợp taken và not-taken.
- Chạy `program/test_program.mem` với dữ liệu trong `program/data_init.mem`; kiểm tra 5 R-type, LW/SW, immediate âm, bảo vệ `$zero`, BEQ taken/not-taken và trạng thái sau lệnh cuối.

## 7. Lấy mẫu tín hiệu và tránh race condition

Với thao tác ghi đồng bộ, chỉ lấy mẫu trạng thái sau cạnh clock tác động và một khoảng trễ nhỏ trong Testbench, hoặc tại pha lấy mẫu tiếp theo. Tránh race condition với nonblocking assignment của DUT.

Trong testbench tích hợp CPU, lấy mẫu `PC` và `instruction` trước cạnh lên để xác định đúng lệnh đang thực thi; sau cạnh lên và một khoảng trễ nhỏ, kiểm tra `PC` kế tiếp cùng trạng thái thanh ghi/bộ nhớ đã cập nhật.

## 8. File khởi tạo bộ nhớ

Sử dụng đường dẫn tương đối từ thư mục làm việc của simulator. Không ghi cứng đường dẫn tuyệt đối phụ thuộc vào máy cá nhân. Trước khi sử dụng `$readmemh`, cần thống nhất và ghi rõ thư mục làm việc.

Instruction Memory và Data Memory khởi tạo toàn bộ 256 word về 0 trước khi nạp nội dung từ file `.mem`. Vì các file khởi tạo hiện có ít dòng hơn độ sâu 256 word, Icarus Verilog có thể phát cảnh báo `$readmemh: Not enough words`. Đây là cảnh báo về số lượng từ được nạp, không phải lỗi compile/simulation; các word chưa được ghi đè vẫn giữ giá trị 0 theo vòng lặp khởi tạo trong RTL. Nhóm giữ cảnh báo này được ghi nhận thay vì sửa RTL chỉ để làm sạch log, bởi thay đổi phạm vi `$readmemh` cần được xác minh riêng trên mọi simulator mà nhóm định hỗ trợ.

## 9. Kết quả mô phỏng

Kết quả của lần chạy CI trên `main`, bao gồm danh sách testbench, các nội dung đã kiểm tra và cảnh báo được ghi nhận, được tổng hợp tại [simulation/test_results.md](../simulation/test_results.md).

## 10. Diễn giải tổ hợp điều khiển Data Memory

| mem_read | mem_write | Hành vi |
|---:|---:|---|
| 0 | 0 | Không đọc, không ghi; `read_data=0`. |
| 0 | 1 | Ghi tại `posedge clk`; `read_data=0`. |
| 1 | 0 | Đọc tổ hợp; không thay đổi trạng thái nhớ. |
| 1 | 1 | Đọc tổ hợp và ghi đồng bộ. Trước cạnh lên, output phản ánh word cũ; sau cạnh lên, output phản ánh word mới. Đây là hành vi của RTL hiện tại, không phải một lệnh MIPS hợp lệ cần CPU phát ra. |

Testbench Data Memory xác minh đủ bốn tổ hợp trên.
