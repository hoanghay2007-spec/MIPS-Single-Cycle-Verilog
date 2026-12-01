# CONTRIBUTIONS — Phân công và phạm vi trách nhiệm

Tài liệu này xác định **thành viên phụ trách những file nào**, phạm vi được phép chỉnh sửa và các nội dung bắt buộc phải phối hợp. Đây là tài liệu phân công, khác với `CONTRIBUTING.md` (hướng dẫn đóng góp code và quy trình Git).

## 1. Bảng phân công module

| Member | Primary RTL ownership | Testbench ownership | Main boundary |
|---|---|---|---|
| Hằng | `src/ALU.v` | `testbench/ALU_Testbench.v` | ALU, Datapath/MUX design coordination, technical interface coordination |
| Dương | `src/Control_Unit.v`, `src/ALU_Control.v` | `testbench/Control_Testbench.v`, `testbench/ALU_Control_Testbench.v` | Decode opcode/funct and generate control signals |
| Đanh | `src/MIPS_Top.v` | `testbench/MIPS_Testbench.v` | Instantiate/connect modules and test the complete CPU |
| Chanh | `src/PC.v`, `src/Instruction_Memory.v`, `src/Sign_Extend.v`, `src/Adder.v`, `src/Branch_Unit.v` | Corresponding PC, Instruction Memory, Sign Extend, Adder and Branch testbenches | Instruction Fetch and Branch Logic |
| Bảo | `src/Register_File.v`, `src/Data_Memory.v` | Corresponding Register File and Data Memory testbenches | Register and data-memory read/write behavior |

## 2. Các file dùng chung

Các file sau được cập nhật theo thống nhất của nhóm, không thành viên nào được tự ý thay đổi:

- `docs/module_interface.md`: Hằng coordinates; every module owner reviews their own port contract; Đanh confirms top-level compatibility.
- `docs/control_signals.md`: Dương maintains the decode/control table; Hằng and Đanh review ALU/Datapath consistency.
- `docs/architecture.md`: Hằng coordinates the architecture diagram and datapath description; all owners verify their blocks.
- `README.md`, `CONTRIBUTIONS.md`, `CONTRIBUTING.md`: team-wide project documents; changes require a Pull Request.

## 3. Các điểm bắt buộc phối hợp

1. **Hằng ↔ Dương:** ALU operation codes, `ALUOp`, `ALU_Control` and `zero` semantics.
2. **Hằng ↔ Chanh:** ALU `zero` output and Branch Unit input; Branch Unit must not create a second register comparator.
3. **Bảo ↔ Đanh:** Register File and Data Memory ports, timing and integration into `MIPS_Top`.
4. **Dương ↔ Đanh:** Control Unit output names/widths and their connections in `MIPS_Top`.
5. **Chanh ↔ Đanh:** PC, instruction address, branch target and next-PC selection.

## 4. Ranh giới trách nhiệm

- A member may edit their owned RTL and testbench files.
- Do not edit another member's RTL without first discussing it and recording agreement in the Pull Request.
- Đanh integrates modules; integration does not mean rewriting another member's implementation.
- No member may independently change shared port names, signal widths, reset polarity, memory depth or control encodings.
- If a contract change is necessary, update the specification first, obtain affected owners' approval, then update RTL and tests in the same coordinated change.

## 5. Tiêu chí hoàn thành

A module is complete only when:

- [ ] Its ports match `docs/module_interface.md`.
- [ ] Its behavior matches the specification.
- [ ] Its testbench covers normal and boundary cases.
- [ ] It compiles with the agreed simulator.
- [ ] Its owner has opened a Pull Request.
- [ ] Review comments are resolved.
