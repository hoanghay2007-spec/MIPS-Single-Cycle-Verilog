# Bộ xử lý MIPS 32-bit Single-Cycle (Verilog HDL)

Đồ án nhóm môn **Kiến trúc máy tính**: nghiên cứu, thiết kế và mô phỏng bộ xử lý MIPS 32-bit Single-Cycle bằng ngôn ngữ Verilog HDL.

> Đây là kho mã nguồn chính thức của nhóm. Mọi thành viên phải đọc `CONTRIBUTIONS.md`, `CONTRIBUTING.md` và `docs/module_interface.md` trước khi bắt đầu lập trình.

## 1. Phạm vi hiện thực

CPU hiện thực đúng 8 lệnh sau:

| Instruction | Format | Chức năng |
|---|---|---|
| ADD | R-type | `rd = rs + rt` |
| SUB | R-type | `rd = rs - rt` |
| AND | R-type | `rd = rs & rt` |
| OR | R-type | `rd = rs | rt` |
| SLT | R-type | `rd = (signed(rs) < signed(rt)) ? 1 : 0` |
| LW | I-type | `rt = Memory[rs + sign_ext(imm)]` |
| SW | I-type | `Memory[rs + sign_ext(imm)] = rt` |
| BEQ | I-type | Nhảy khi `rs == rt` |

J-type chỉ trình bày lý thuyết, không hiện thực. Không hỗ trợ pipeline, hazard, byte/halfword, exception hoặc interrupt.

## 2. Cấu hình kỹ thuật thống nhất

- Kiến trúc MIPS, dữ liệu 32-bit và lệnh 32-bit.
- Single-Cycle: mỗi lệnh hoàn thành trong một chu kỳ clock.
- 32 thanh ghi, mỗi thanh ghi 32-bit; 2 cổng đọc và 1 cổng ghi.
- Instruction Memory: 256 word x 32-bit.
- Data Memory: 256 word x 32-bit.
- `clk`: positive-edge triggered.
- `reset`: synchronous, active-high.
- Register File read và Data Memory read: combinational.
- Register File write và Data Memory write: `posedge clk`.
- Memory truy cập theo word, địa chỉ word-aligned.
- CI sử dụng **Icarus Verilog 12.0** (`iverilog` và `vvp`) trên GitHub Actions; môi trường CI được ghi nhận trong `simulation/test_results.md`.

Tên port, mã điều khiển và các quy tắc chi tiết được quy định trong `docs/module_interface.md`.

## 3. Cấu trúc repository

```text
.github/                 GitHub issue/PR templates and CI workflow
src/                     11 RTL modules
testbench/               Unit testbenches and CPU testbenches
program/                 Instruction/data initialization files
docs/                    Architecture and interface specifications
simulation/              Simulation results and waveform notes
requirements.md          Toolchain and local build requirements
requirements.txt         Python dependency note (no Python packages required)
run.bat                  Windows script to compile and run all Testbenches
README.md
CONTRIBUTIONS.md         Ownership and task boundaries
CONTRIBUTING.md          Branch, commit, review rules
CODE_OF_CONDUCT.md       Team collaboration rules
```

## 4. Danh sách module

`PC`, `Instruction_Memory`, `Sign_Extend`, `Adder`, `Branch_Unit`, `Register_File`, `ALU`, `Control_Unit`, `ALU_Control`, `Data_Memory`, `MIPS_Top`.

## 5. Trước khi lập trình

1. Đọc `CONTRIBUTIONS.md` để biết module và nhiệm vụ được phân công.
2. Đọc `docs/module_interface.md`; không tự đặt tên hoặc đổi tên port.
3. Đọc `docs/control_signals.md` để nắm quy ước tín hiệu điều khiển.
4. Chỉ chỉnh sửa module và Testbench thuộc phạm vi được giao.
5. Chạy Testbench trước khi tạo Pull Request.
6. Không push trực tiếp lên nhánh `main`.

## 6. Build và test

Đọc [requirements.md](requirements.md) trước khi build. Luôn chạy lệnh từ thư mục gốc repository vì các file `$readmemh` dùng đường dẫn tương đối `program/...`.

### Build và chạy một Testbench

```bash
mkdir -p build
iverilog -g2012 -Wall -s MIPS_Testbench -o build/mips_tb src/*.v testbench/MIPS_Testbench.v
vvp build/mips_tb
```

MIPS_Testbench tạo `build/mips_wave.vcd`. Hai testbench tích hợp khác tạo:

- `build/mips_addressing_wave.vcd`
- `build/mips_sample_program_wave.vcd`

### Chạy toàn bộ 14 Testbench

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
  iverilog -g2012 -Wall -s "${tb}" -o "build/${tb}" src/*.v "testbench/${tb}.v"
  vvp "build/${tb}"
done
```

Chi tiết từng testbench, working directory và cách mở waveform được mô tả tại [docs/simulation_guide.md](docs/simulation_guide.md).

### Chạy trên Windows (PowerShell / VS Code)

Repository có sẵn file `run.bat` để chạy tự động toàn bộ Testbench mà không cần nhập danh sách lệnh dài.

1. Cài **Icarus Verilog 12.0** và bảo đảm hai lệnh `iverilog`, `vvp` đã có trong `PATH`.
2. Tải ZIP repository và giải nén vào đường dẫn không dấu, ví dụ `D:\\KTMT\\MIPS-Single-Cycle-Verilog`.
3. Mở thư mục gốc repository bằng VS Code, chọn **Terminal → New Terminal**.
4. Chạy:

```powershell
.\\run.bat
```

Hoặc chạy từ Command Prompt:

```cmd
run.bat
```

Script sẽ tự tìm các file `testbench\\*_Testbench.v`, biên dịch từng Testbench cùng các module trong `src\\`, rồi chạy bằng `vvp`. Script dừng khi gặp lỗi compile hoặc simulation. Khi hoàn tất, kiểm tra log từng Testbench để xác nhận các kết quả mong đợi; thông báo hoàn tất không thay thế việc kiểm tra assertion/expected-versus-actual.

**Lưu ý:** Chạy từ thư mục gốc repository để các đường dẫn `$readmemh("program/...")` được phân giải đúng. Tránh đặt project trong đường dẫn có dấu hoặc ký tự đặc biệt vì một số bản build Icarus Verilog trên Windows có thể xử lý đường dẫn Unicode không nhất quán.

## 7. Quy trình làm việc với Git

```bash
git checkout main
git pull origin main
git checkout -b feature/<your-task>
# edit and test
git add .
git commit -m "feat: describe your change"
git push -u origin feature/<your-task>
```

Sau đó tạo Pull Request trên GitHub. Người review phải kiểm tra giao diện module và kết quả kiểm thử trước khi merge.

## 8. Tài liệu dự án

- [Task ownership](CONTRIBUTIONS.md)
- [Contribution workflow](CONTRIBUTING.md)
- [Technical interface contract](docs/module_interface.md)
- [Architecture](docs/architecture.md)
- [Control signals](docs/control_signals.md)
- [Simulation guide](docs/simulation_guide.md)
- [Requirements / toolchain](requirements.md)
- [Python dependency note](requirements.txt)
- [Windows test runner](run.bat)
- [Kết quả kiểm thử](simulation/test_results.md)
- [Chương trình mẫu](program/test_program.mem) và [dữ liệu khởi tạo](program/data_init.mem)

## 9. Trạng thái dự án

- Đã tích hợp 11 module RTL cho MIPS 32-bit Single-Cycle trong phạm vi 8 lệnh nêu tại Mục 1.
- Đã có 14 testbench: kiểm thử module, trường hợp biên, kiểm thử tích hợp CPU và chương trình mẫu.
- GitHub Actions sử dụng Icarus Verilog 12.0 để biên dịch và chạy toàn bộ 14 testbench.
- HEAD `main` hiện tại `f32151137ac89273e1b20d9547e782595c8ab015` đã được CI run #74 xác nhận thành công; xem [kết quả CI](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48744341964).
- Ba waveform tích hợp (chương trình cơ bản, negative addressing/backward branch và chương trình mẫu) được lưu thành artifact riêng trong GitHub Actions.

Kết quả CI là bằng chứng mô phỏng cho các ca kiểm thử đã viết, không thay thế formal verification hoặc kiểm chứng trên mọi chương trình MIPS.
