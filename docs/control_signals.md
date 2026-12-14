# Control Signals and Instruction Decode

## 1. Các tín hiệu đầu ra của Main Control

All signal names and widths are defined in `module_interface.md`.

| Signal | Width | Purpose |
|---|---:|---|
| `reg_dst` | 1 | Select `rd` (1) or `rt` (0) |
| `alu_src` | 1 | Select register operand (0) or sign-extended immediate (1) |
| `mem_to_reg` | 1 | Select ALU result (0) or memory data (1) for writeback |
| `reg_write` | 1 | Register File write enable |
| `mem_read` | 1 | Data Memory read enable |
| `mem_write` | 1 | Data Memory write enable |
| `branch` | 1 | Enable BEQ branch decision |
| `alu_op` | 2 | Operation category sent to ALU_Control |

## 2. Bảng tín hiệu điều khiển chính

| Instruction | reg_dst | alu_src | mem_to_reg | reg_write | mem_read | mem_write | branch | alu_op |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| R-type | 1 | 0 | 0 | 1 | 0 | 0 | 0 | 10 |
| LW | 0 | 1 | 1 | 1 | 1 | 0 | 0 | 00 |
| SW | X | 1 | X | 0 | 0 | 1 | 0 | 00 |
| BEQ | X | 0 | X | 0 | 0 | 0 | 1 | 01 |

`X` (don't-care) nghĩa là đầu ra MUX tương ứng không được sử dụng về mặt kiến trúc đối với lệnh đó.

## 3. Bảng mã điều khiển ALU

| alu_op | funct | ALU operation | alu_control |
|---|---|---|---|
| 00 | XXXXXX | ADD | 0000 |
| 01 | XXXXXX | SUB | 0001 |
| 10 | 100000 | ADD | 0000 |
| 10 | 100010 | SUB | 0001 |
| 10 | 100100 | AND | 0010 |
| 10 | 100101 | OR | 0011 |
| 10 | 101010 | SLT signed | 0100 |
| Other | Other | Reserved | 1111 |

## 4. Kết nối tín hiệu BEQ

ALU calculates `rs - rt`. When equal, ALU result is zero and `zero=1`.

`branch_taken = branch & zero`

`next_pc = branch_taken ? branch_target : pc_plus4`

Branch target:

`branch_target = pc_plus4 + (extended_immediate << 2)`
