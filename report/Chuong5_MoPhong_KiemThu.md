# CHƯƠNG 5: MÔ PHỎNG, KIỂM THỬ VÀ ĐÁNH GIÁ HỆ THỐNG

## 5.1. Công cụ và môi trường mô phỏng

- **Ngôn ngữ mô tả phần cứng:** Verilog HDL.
- **Simulator:** Icarus Verilog 12.0, sử dụng `iverilog` để biên dịch và `vvp` để chạy mô phỏng.
- **Waveform viewer:** GTKWave có thể dùng để mở các file VCD được xuất từ Testbench.
- **Môi trường CI:** GitHub Actions, GitHub-hosted runner Ubuntu. Ubuntu là môi trường máy ảo do GitHub cung cấp; thành viên không cần cài Ubuntu để chạy CI.
- **Cấu hình CPU:** MIPS 32-bit Single-Cycle, 32 thanh ghi 32-bit; Instruction Memory và Data Memory có độ sâu 256 word x 32-bit.
- **Quy ước đồng bộ:** PC, Register File và Data Memory cập nhật tại cạnh lên `posedge clk`; reset đồng bộ, active-high. Đọc Register File và Data Memory là logic tổ hợp.
- **Quy ước địa chỉ:** truy cập word-aligned; word index lấy từ địa chỉ byte theo quy ước của RTL.

## 5.2. Quy trình biên dịch và mô phỏng

Quy trình kiểm thử được tự động hóa trong workflow `Verilog Simulation`:

1. Checkout repository tại commit cần kiểm tra.
2. Cài đặt Icarus Verilog trên runner.
3. Biên dịch riêng từng Testbench cùng các module RTL trong `src/`.
4. Chạy mô phỏng bằng `vvp`; các assertion dùng `$fatal` làm workflow thất bại nếu phát hiện sai lệch.
5. Các Testbench tích hợp xuất waveform bằng `$dumpfile` và `$dumpvars`.
6. GitHub Actions upload các file VCD thành artifact để tải về và mở bằng GTKWave.

Có thể chạy một Testbench từ thư mục gốc repository bằng lệnh:

```bash
mkdir -p build
iverilog -g2012 -Wall -s MIPS_SampleProgram_Testbench -o build/sample_tb src/*.v testbench/MIPS_SampleProgram_Testbench.v
vvp build/sample_tb
```

Cần chạy từ thư mục gốc vì các lệnh `$readmemh` sử dụng đường dẫn tương đối trong thư mục `program/`.

## 5.3. Kịch bản kiểm thử

Các Testbench bao phủ kiểm thử module, trường hợp biên và kiểm thử tích hợp CPU. Register File được kiểm tra reset lại sau khi đã ghi dữ liệu vào các thanh ghi khác 0. Data Memory được kiểm tra đủ bốn tổ hợp `mem_read/mem_write`. Những nội dung trọng tâm theo phạm vi đồ án gồm:

| Nhóm | Nội dung | Tiêu chí xác nhận |
|---|---|---|
| R-type | ADD, SUB, AND, OR, SLT | ALU thực hiện đúng phép toán và ghi đúng thanh ghi đích |
| LW | Đọc Data Memory | Thanh ghi đích nhận đúng dữ liệu |
| SW | Ghi Data Memory | Ô nhớ đích lưu đúng dữ liệu từ thanh ghi |
| BEQ Taken | Hai toán hạng bằng nhau | PC chuyển đến branch target |
| BEQ Not Taken | Hai toán hạng khác nhau | PC tiếp tục bằng PC + 4 |
| Negative Immediate | Offset âm ở LW/SW | Sign extension và địa chỉ hiệu dụng chính xác |
| Backward Branch | BEQ với offset âm | PC có thể quay về lệnh trước; cả taken và not-taken được kiểm tra |
| $zero | Thử ghi vào thanh ghi 0 | Giá trị thanh ghi 0 luôn bằng 0 |

### 5.3.1. Chương trình mẫu khôi phục từ branch feature/integration

Hai file dữ liệu trước đây nằm trên branch `feature/integration` được đưa trở lại repository:

- `program/test_program.mem`: 14 instruction word.
- `program/data_init.mem`: ba data word khởi tạo: 8, 5 và -3 (dạng bù 2).

Testbench `MIPS_SampleProgram_Testbench` nạp hai file này vào Instruction Memory và Data Memory sau reset, sau đó kiểm tra kết quả của chương trình. Chương trình có 14 lệnh trong image; lệnh tại PC `0x30` là lệnh bị bỏ qua khi BEQ taken, nên CPU thực thi 13 lệnh.

### 5.3.2. Đối chiếu kết quả mong đợi và mô phỏng

| PC | Instruction (hex) | Lệnh | Kết quả mong đợi và được assertion kiểm tra |
|---:|---|---|---|
| 0x00 | `8C080000` | LW $t0, 0($zero) | $t0 = 8 |
| 0x04 | `8D09FFFC` | LW $t1, -4($t0) | Địa chỉ hiệu dụng = 4; $t1 = 5 |
| 0x08 | `8C0A0008` | LW $t2, 8($zero) | $t2 = -3 |
| 0x0C | `01095820` | ADD $t3, $t0, $t1 | $t3 = 13 |
| 0x10 | `01096022` | SUB $t4, $t0, $t1 | $t4 = 3 |
| 0x14 | `01696824` | AND $t5, $t3, $t1 | $t5 = 5 |
| 0x18 | `01097025` | OR $t6, $t0, $t1 | $t6 = 13 |
| 0x1C | `0149782A` | SLT $t7, $t2, $t1 | So sánh signed: -3 < 5, nên $t7 = 1 |
| 0x20 | `01090020` | ADD $zero, $t0, $t1 | $zero vẫn bằng 0 |
| 0x24 | `AC0B000C` | SW $t3, 12($zero) | Data Memory word 3 = 13 |
| 0x28 | `11090002` | BEQ $t0, $t1, 2 | Not taken; next PC = 0x2C |
| 0x2C | `116E0001` | BEQ $t3, $t6, 1 | Taken; next PC = 0x34 |
| 0x30 | `016B5822` | SUB $t3, $t3, $t3 | Bị bỏ qua; $t3 vẫn bằng 13 |
| 0x34 | `AC0F0010` | SW $t7, 16($zero) | Data Memory word 4 = 1 |

Các giá trị trên được kiểm tra bằng assertion trong Testbench. Log CI ghi nhận PC, instruction và next PC của 13 lệnh thực thi; Testbench kết thúc với thông báo PASS.

### 5.3.3. Kiểm thử offset âm và nhánh lùi

`MIPS_Addressing_Testbench` thực hiện 8 bước kiểm tra. Kết quả PC quan sát được:

| Bước | PC trước | Instruction | PC sau | Nội dung |
|---:|---:|---|---:|---|
| 1 | 0x00 | `8C22FFFC` | 0x04 | LW với immediate -4 |
| 2 | 0x04 | `AC22FFF8` | 0x08 | SW với immediate -8 |
| 3 | 0x08 | `00001820` | 0x0C | Khởi tạo giá trị đếm |
| 4 | 0x0C | `00641820` | 0x10 | ADD tăng bộ đếm |
| 5 | 0x10 | `1064FFFE` | 0x0C | BEQ taken, nhánh lùi |
| 6 | 0x0C | `00641820` | 0x10 | Thực thi lại ADD |
| 7 | 0x10 | `1064FFFE` | 0x14 | BEQ not-taken |
| 8 | 0x14 | `8C25FFF8` | 0x18 | LW đọc lại dữ liệu đã SW |

Tất cả assertion của testbench này đều đạt trong CI.

## 5.4. Phân tích waveform và minh chứng

Ba waveform được tạo từ ba Testbench tích hợp. Các file VCD được upload trong lần chạy GitHub Actions #74:

- [Waveform chương trình CPU cơ bản](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48744341964/artifacts/16499583625)
- [Waveform negative immediate và backward branch](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48744341964/artifacts/16499054587)
- [Waveform chương trình mẫu 14 instruction](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48744341964/artifacts/16499623312)

Mở file VCD bằng GTKWave và chọn các tín hiệu phù hợp với từng nội dung phân tích:

1. **Instruction Fetch:** `clk`, `reset`, `pc_out`, `instruction`. Quan sát PC thay đổi theo từng cạnh lên và instruction tương ứng với địa chỉ PC.
2. **Datapath và Write Back:** `alu_result`, `zero`, `reg_write`, `write_reg`, `write_data`, `read_data1`, `read_data2`. Quan sát phép toán ALU và dữ liệu được ghi về Register File.
3. **Memory:** `mem_read`, `mem_write`, `alu_result` (địa chỉ hiệu dụng), `read_data`, `write_data`. Đối chiếu thời điểm LW/SW với dữ liệu đọc/ghi.
4. **Branch:** `branch`, `zero`, `branch_taken`, `branch_target`, `pc_plus4`, `next_pc`. Với BEQ taken, next PC bằng branch target; với not-taken, next PC bằng PC + 4.

Các tín hiệu nội bộ nằm trong hierarchy của `dut`; tên hiển thị đầy đủ trong GTKWave có thể gồm tiền tố instance, ví dụ `dut.u_alu.alu_result`. Không nên đưa toàn bộ tín hiệu vào một ảnh vì waveform sẽ khó đọc. Nên tách ảnh thành các nhóm Instruction Fetch, Datapath/Memory và Branch; mỗi ảnh cần có thang thời gian và tên tín hiệu rõ ràng.

**Lưu ý về minh chứng:** artifact VCD là dữ liệu waveform thực tế được sinh ra bởi simulator. Ảnh chụp đưa vào bản báo cáo cần được chụp trực tiếp từ GTKWave sau khi mở đúng artifact; không dùng hình minh họa tự dựng thay cho kết quả mô phỏng.

## 5.5. Kết quả CI, cảnh báo và đánh giá

Lần chạy GitHub Actions #74 trên commit `f32151137ac89273e1b20d9547e782595c8ab015` có kết quả **Success**. Toàn bộ 14 Testbench được biên dịch và mô phỏng thành công; cả ba bước upload waveform đều hoàn thành.

Trong log có cảnh báo `$readmemh: Not enough words` vì file chương trình mẫu chứa ít word hơn độ sâu mảng 256 word. Đây là cảnh báo về số lượng phần tử được nạp, không phải lỗi assertion hay lỗi mô phỏng trong lần chạy này. Các vùng còn lại được khởi tạo về 0 trong RTL trước khi nạp file. Nhóm cần giữ lại thông tin cảnh báo khi mô tả kết quả, không nên ghi rằng log hoàn toàn không có warning.

### 5.5.1. Đánh giá mức độ đáp ứng

- Đã kiểm thử 5 lệnh R-type: ADD, SUB, AND, OR và SLT.
- Đã kiểm thử LW/SW, bao gồm immediate âm và đọc lại dữ liệu sau khi ghi.
- Đã kiểm thử BEQ taken/not-taken, bao gồm nhánh lùi với offset âm.
- Đã kiểm tra cập nhật PC, kết quả ghi thanh ghi, dữ liệu bộ nhớ và bất biến của thanh ghi $zero.
- Đã lưu waveform cho chương trình cơ bản, kiểm thử địa chỉ/nhánh lùi và chương trình mẫu.

### 5.5.2. Hạn chế

- Đây là directed simulation theo các kịch bản đã thiết kế, không phải formal verification và không chứng minh đúng với mọi chuỗi instruction có thể có.
- Testbench dùng hierarchical access để nạp fixture và kiểm tra trạng thái nội bộ; đây là phương pháp kiểm thử mô phỏng, không phải cổng giao tiếp bên ngoài của CPU.
- Chưa đánh giá timing, area, tần số tối đa hoặc hiệu năng trên FPGA/ASIC.
- CPU vẫn giới hạn trong tập lệnh con 8 lệnh; J-type chỉ trình bày lý thuyết, chưa triển khai. Chưa hỗ trợ pipeline, hazard, truy cập byte/halfword, exception và interrupt.



## 5.6. Đối chiếu Expected / Actual cho tám instruction

Các giá trị Actual dưới đây là trạng thái được Testbench đọc trực tiếp từ DUT sau cạnh lên clock; chúng không phải giá trị suy đoán từ instruction encoding.

| Instruction | Expected | Actual | Kết quả |
|---|---|---|---|
| ADD | `$t3 = 13` | `$t3 = 13` | PASS |
| SUB | `$t4 = 3` | `$t4 = 3` | PASS |
| AND | `$t5 = 5` | `$t5 = 5` | PASS |
| OR | `$t6 = 13` | `$t6 = 13` | PASS |
| SLT | Signed: `-3 < 5`, nên `$t7 = 1` | `$t7 = 1` | PASS |
| LW | `$t0=8`, `$t1=5`, `$t2=0xFFFFFFFD` | Các thanh ghi nhận đúng các giá trị trên | PASS |
| SW | `Mem[3]=13`, `Mem[4]=1` | Hai word nhớ bằng đúng các giá trị trên | PASS |
| BEQ | Not-taken: `PC=0x2C`; taken: `PC=0x34` | PC sau hai nhánh khớp expected | PASS |

## 5.7. Kiểm thử bổ sung ở mức module

- **Register File reset lại:** sau khi ghi `0x12345678` vào register 5 và `0x87654321` vào register 6, Testbench kích hoạt synchronous reset lần nữa và xác nhận cả hai register trở về 0.
- **Data Memory control matrix:** `00` không đọc/ghi; `01` ghi; `10` đọc; `11` đọc tổ hợp đồng thời ghi đồng bộ. Ở tổ hợp `11`, Testbench xác nhận dữ liệu cũ trước cạnh lên và dữ liệu mới sau cạnh lên.
- **Toolchain traceability:** workflow in phiên bản `iverilog`, `vvp` và thông tin runner để log từng lần chạy có thể truy vết. CI dùng `ubuntu-latest`, do đó không tuyên bố package version cố định giữa các lần chạy.

Cảnh báo `$readmemh: Not enough words` vẫn được ghi nhận. Nhóm không thay đổi RTL chỉ để loại bỏ warning; muốn giới hạn phạm vi nạp hoặc bổ sung image đủ 256 word cần kiểm tra tính tương thích simulator và xác nhận không đổi dữ liệu bộ nhớ.
