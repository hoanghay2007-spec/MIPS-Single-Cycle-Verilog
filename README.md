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

## 6. Quy trình làm việc với Git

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

## 7. Tài liệu dự án

- [Task ownership](CONTRIBUTIONS.md)
- [Contribution workflow](CONTRIBUTING.md)
- [Technical interface contract](docs/module_interface.md)
- [Architecture](docs/architecture.md)
- [Control signals](docs/control_signals.md)
- [Simulation guide](docs/simulation_guide.md)
- [Kết quả kiểm thử](simulation/test_results.md)
- [Technical & Verification Audit](docs/level3_technical_verification_audit.md)
- [Presentation outline](docs/presentation_outline.md)
- [Chương trình mẫu](program/test_program.mem) và [dữ liệu khởi tạo](program/data_init.mem)

## 8. Trạng thái dự án

- Đã tích hợp 11 module RTL cho MIPS 32-bit Single-Cycle trong phạm vi 8 lệnh nêu tại Mục 1.
- Đã có 14 testbench: kiểm thử module, trường hợp biên, kiểm thử tích hợp CPU và chương trình mẫu.
- GitHub Actions sử dụng Icarus Verilog để biên dịch và chạy toàn bộ 14 testbench.
- Lần chạy CI đầy đủ gần nhất trên `main` trước đợt audit tài liệu đã hoàn thành thành công; xem [kết quả CI](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48740326025).
- Ba waveform tích hợp (chương trình cơ bản, negative addressing/backward branch và chương trình mẫu) được lưu thành artifact riêng trong GitHub Actions.

Kết quả CI là bằng chứng mô phỏng cho các ca kiểm thử đã viết, không thay thế formal verification hoặc kiểm chứng trên mọi chương trình MIPS.
