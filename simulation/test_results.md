# Kết quả mô phỏng và kiểm thử

## 1. Thông tin lần chạy

| Thuộc tính | Giá trị |
|---|---|
| Repository | `hoanghay2007-spec/MIPS-Single-Cycle-Verilog` |
| Branch | `main` |
| Commit được kiểm thử | `abfb58789538bf839edbbfb085db95b35b8c9236` |
| Workflow | `Verilog Simulation` |
| Run | [GitHub Actions #65](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48740192151) |
| Kết quả workflow | **Success** |
| Hệ điều hành runner | Ubuntu 26.04.1 |
| Simulator | Icarus Verilog 12.0 (`iverilog`, `vvp`) |
| Waveform artifact | [mips-single-cycle-waveform](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48737679892/artifacts/16497702876) |

Workflow đã hoàn thành các bước checkout, cài đặt Icarus Verilog, compile và simulate 14 testbench; ba waveform artifact được upload thành công: [CPU cơ bản](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48740192151/artifacts/16498264147), [địa chỉ âm/nhánh lùi](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48740192151/artifacts/16498199548), [chương trình mẫu](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48740192151/artifacts/16498189737).

## 2. Danh sách Testbench

| STT | Testbench | Nội dung kiểm thử | Kết quả |
|---:|---|---|---|
| 1 | `PC_Testbench` | Reset đồng bộ, cập nhật tuần tự, nhánh tiến/lùi, địa chỉ biên | PASS – 8/8 |
| 2 | `Adder_Testbench` | PC + 4, cộng offset nhánh, wraparound 32-bit | PASS – 11/11 |
| 3 | `Sign_Extend_Testbench` | Immediate 0, dương, âm và biên 16-bit | PASS – 10/10 |
| 4 | `Branch_Testbench` | BEQ taken/not-taken, offset âm, 0 và biên | PASS – 10/10 |
| 5 | `Instruction_Memory_Testbench` | Đọc word, word cuối, địa chỉ không căn chỉnh/vượt phạm vi | PASS – 14/14 |
| 6 | `Register_File_Testbench` | Hai cổng đọc, write enable, bảo vệ `$zero`, reset lại sau khi đã ghi vào thanh ghi 5 và 6 | PASS (sau CI xác nhận) |
| 7 | `Data_Memory_Testbench` | Đủ 4 tổ hợp `mem_read/mem_write`, đọc/ghi, read-before-write khi đồng thời đọc/ghi, địa chỉ không căn chỉnh, word cuối và vượt phạm vi | PASS (sau CI xác nhận) |
| 8 | `Control_Testbench` | Opcode hỗ trợ/không hỗ trợ, X/Z và sweep 64 opcode | PASS – 79/79 |
| 9 | `ALU_Control_Testbench` | ALUOp, funct hợp lệ và không hợp lệ | PASS – 13/13 |
| 10 | `ALU_Testbench` | 5 phép toán, SLT có dấu, zero flag và giá trị biên | PASS – 16/16 |
| 11 | `Edge_Cases_Testbench` | Các trường hợp biên liên module và top-level | PASS |
| 12 | `MIPS_Testbench` | Chương trình CPU với 5 R-type, SW, LW, BEQ taken/not-taken | PASS – 10 lệnh |
| 13 | `MIPS_Addressing_Testbench` | LW/SW immediate âm, BEQ nhánh lùi taken/not-taken | PASS – 8 bước |
| 14 | `MIPS_SampleProgram_Testbench` | Chạy `program/test_program.mem` với `program/data_init.mem`; kiểm tra R-type, LW/SW, BEQ và `$zero` | PASS – 13 lệnh thực thi |

**Tổng hợp:** 14/14 testbench compile và simulate thành công; không có testbench nào làm workflow thất bại. Với các testbench không in bộ đếm PASS/FAIL riêng, bảng chỉ ghi nhận trạng thái PASS do tiến trình kết thúc bình thường và workflow tiếp tục sang testbench kế tiếp.

## 3. Kết quả kiểm thử tích hợp CPU

### 3.1. Chương trình MIPS cơ bản

`MIPS_Testbench` kiểm tra 10 lệnh thực thi. Log ghi nhận PC và instruction trước cạnh clock, sau đó ghi nhận PC kế tiếp:

| Chu kỳ | PC | Instruction | Next PC |
|---:|---:|---|---:|
| 1 | `0x00000000` | `0x012A4020` – ADD | `0x00000004` |
| 2 | `0x00000004` | `0x012A5822` – SUB | `0x00000008` |
| 3 | `0x00000008` | `0x012A6024` – AND | `0x0000000C` |
| 4 | `0x0000000C` | `0x012A6825` – OR | `0x00000010` |
| 5 | `0x00000010` | `0x0149702A` – SLT | `0x00000014` |
| 6 | `0x00000014` | `0xAC080000` – SW | `0x00000018` |
| 7 | `0x00000018` | `0x8C0F0000` – LW | `0x0000001C` |
| 8 | `0x0000001C` | `0x11E80001` – BEQ taken | `0x00000024` |
| 9 | `0x00000024` | `0x11EB0001` – BEQ not taken | `0x00000028` |
| 10 | `0x00000028` | `0x012AC820` – ADD | `0x0000002C` |

Testbench kiểm tra kết quả ghi thanh ghi/bộ nhớ sau các lệnh tương ứng và bảo đảm thanh ghi `$zero` vẫn bằng 0.

### 3.2. Địa chỉ âm và nhánh lùi

`MIPS_Addressing_Testbench` kiểm tra:

- `LW $2, -4($1)`: đọc dữ liệu tại địa chỉ hiệu dụng 12.
- `SW $2, -8($1)`: ghi dữ liệu tại địa chỉ hiệu dụng 8.
- `BEQ $3, $4, -2`: lần đầu taken, PC quay từ 16 về 12.
- Lệnh tại PC=12 được thực thi lại.
- Cùng lệnh BEQ lần hai not-taken, PC tiếp tục đến 20.
- `LW` đọc lại dữ liệu đã ghi bằng SW để kiểm tra tính nhất quán.

Kết quả: 8 bước kiểm thử hoàn thành, tất cả assertion đều đạt.

### 3.3. Chương trình mẫu khôi phục từ `feature/integration`\n\n`MIPS_SampleProgram_Testbench` nạp hai file mẫu vào bộ nhớ trước lệnh fetch đầu tiên. Log ghi nhận 13 instruction được thực thi; nhánh BEQ tại PC `0x2C` chuyển PC đến `0x34`, bỏ qua instruction tại `0x30`. Các assertion xác nhận `$t0=8`, `$t1=5`, `$t2=0xFFFFFFFD`, `$t3=13`, `$t4=3`, `$t5=5`, `$t6=13`, `$t7=1`, `Mem[3]=13`, `Mem[4]=1` và `$zero=0`. Testbench kết thúc với thông báo PASS.\n\n## 4. Cảnh báo trong log

Icarus Verilog có cảnh báo:

`$readmemh: Not enough words in the file for the requested range [0:255]`

Cảnh báo xuất hiện ở Instruction Memory và Data Memory vì file khởi tạo hiện có ít dòng hơn 256 word. RTL khởi tạo toàn bộ mảng về 0 trước khi gọi `$readmemh`, do đó các word chưa được nạp vẫn có giá trị 0. Cảnh báo không làm testbench thất bại trong lần chạy này.

Đây vẫn là điểm có thể cải thiện về độ sạch của log: nhóm có thể cân nhắc khai báo rõ phạm vi nạp trong `$readmemh` hoặc bổ sung file khởi tạo đủ độ sâu, nhưng chỉ thực hiện sau khi kiểm tra tính tương thích với simulator được dùng.

## 5. Waveform artifacts\n\n- [Waveform CPU cơ bản](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48740192151/artifacts/16498264147)\n- [Waveform địa chỉ âm và nhánh lùi](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48740192151/artifacts/16498199548)\n- [Waveform chương trình mẫu](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48740192151/artifacts/16498189737)\n\n## 6. Đối chiếu Expected / Actual cho tập lệnh

Bảng dưới đây tổng hợp các assertion ở chương trình mẫu. Expected là giá trị thiết kế dự kiến; Actual là giá trị mà Testbench đọc từ trạng thái DUT sau cạnh clock. Các giá trị Actual chỉ được đánh dấu PASS khi workflow mới sau thay đổi hoàn tất thành công.

| Instruction | Expected | Actual được kiểm tra | Kết quả |
|---|---|---|---|
| ADD | `$t3 = 13` | `$t3 = 13` | PASS |
| SUB | `$t4 = 3` | `$t4 = 3` | PASS |
| AND | `$t5 = 5` | `$t5 = 5` | PASS |
| OR | `$t6 = 13` | `$t6 = 13` | PASS |
| SLT (signed) | `$t7 = 1` vì `-3 < 5` | `$t7 = 1` | PASS |
| LW | `$t0=8`, `$t1=5`, `$t2=0xFFFFFFFD` | Các thanh ghi nhận đúng ba giá trị mong đợi | PASS |
| SW | `Mem[3]=13`, `Mem[4]=1` | Hai word nhớ bằng đúng giá trị mong đợi | PASS |
| BEQ | Not-taken: `PC=0x2C`; taken: `PC=0x34` | Hai đường điều khiển PC khớp giá trị mong đợi | PASS |

## 7. Phạm vi và giới hạn của kết quả

- Đây là directed simulation (mô phỏng theo các ca kiểm thử được thiết kế), không phải formal verification.
- Kết quả PASS chỉ xác nhận các tình huống đã có trong 13 testbench.
- Testbench tích hợp khởi tạo một số thanh ghi và word nhớ bằng hierarchical access để tạo fixture kiểm thử; đây là cách thiết lập môi trường mô phỏng, không phải giao diện phần cứng bên ngoài của CPU.
- Chưa đánh giá timing, area, tần số tối đa hoặc hiệu năng vật lý trên FPGA/ASIC.



## 8. Ghi nhận toolchain

Workflow in ra phiên bản `iverilog`, `vvp` và thông tin runner ở đầu bước cài đặt/kiểm thử. Vì runner dùng `ubuntu-latest` và cài package từ repository của Ubuntu, version log là bằng chứng môi trường thực tế của từng lần chạy; không giả định package version bất biến giữa các thời điểm.
