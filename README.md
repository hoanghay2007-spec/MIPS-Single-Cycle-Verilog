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
- Công cụ mô phỏng: nhóm chọn **một** trong hai công cụ ModelSim hoặc QuestaSim và ghi phiên bản sử dụng trong `docs/simulation_guide.md`.

Tên port, mã điều khiển và các quy tắc chi tiết được quy định trong `docs/module_interface.md`.

## 3. Cấu trúc repository

```text
.github/                 GitHub issue/PR templates
src/                     11 RTL modules
testbench/               Unit testbenches and CPU testbench
program/                 Instruction/data initialization files
docs/                    Architecture and interface specifications
report/                  Group report materials
simulation/              Simulation logs and waveforms
README.md
CONTRIBUTIONS.md         Ownership and task boundaries
CONTRIBUTING.md          Branch, commit, review rules
CODE_OF_CONDUCT.md       Team collaboration rules
CHANGELOG.md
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

## 8. Trạng thái dự án

Repository đang ở giai đoạn khởi tạo. Các file RTL và Testbench hiện là file khung, chưa phải phần hiện thực hoàn chỉnh. Một module chỉ được xem là hoàn thành khi đã có code, biên dịch thành công và vượt qua các kiểm thử.
