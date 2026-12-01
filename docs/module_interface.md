# Quy chuẩn giao diện các module

**Đây là tài liệu chuẩn duy nhất quy định tên module RTL, port, độ rộng bit và hành vi của từng module.**
Không được tự triển khai giao diện khác khi chưa có thay đổi quy chuẩn được cả nhóm chấp thuận.

## 1. Thông số và quy ước chung

| Item | Contract |
|---|---|
| ISA subset | ADD, SUB, AND, OR, SLT, LW, SW, BEQ |
| Data/instruction width | 32 bits |
| Address width | 32 bits |
| Register File | 32 x 32-bit |
| Register read/write ports | 2 read, 1 write |
| Instruction Memory | 256 x 32-bit words |
| Data Memory | 256 x 32-bit words |
| Immediate | 16 bits, sign-extended to 32 |
| Opcode/funct | 6 bits each |
| Clock | `clk`, active on `posedge` |
| Reset | `reset`, synchronous, active-high |
| Read behavior | Instruction Memory, Register File and Data Memory reads are combinational |
| Write behavior | PC, Register File and Data Memory state update on `posedge clk` |
| Addressing | Word-aligned; word index uses address bits `[9:2]` for 256 words |

Đây là cấu hình triển khai do nhóm lựa chọn. Độ sâu bộ nhớ là thông số của đồ án, không phải yêu cầu cố định của tập lệnh MIPS.

## 2. Mã hóa lệnh

### Trường Opcode

| Instruction class | opcode |
|---|---|
| R-type | `000000` |
| LW | `100011` |
| SW | `101011` |
| BEQ | `000100` |

### Trường Funct của lệnh R-type

| Instruction | funct |
|---|---|
| ADD | `100000` |
| SUB | `100010` |
| AND | `100100` |
| OR | `100101` |
| SLT | `101010` |

## 3. Mã hóa phép toán ALU

`alu_control` is 4-bit:

| Operation | Code |
|---|---|
| ADD | `0000` |
| SUB | `0001` |
| AND | `0010` |
| OR | `0011` |
| SLT | `0100` |
| Invalid/reserved | `1111` |

`zero` is asserted when `alu_result == 32'b0`. SLT is signed two's-complement comparison.

## 4. Mã hóa tín hiệu Main Control

`alu_op` is 2-bit:

| alu_op | Meaning |
|---|---|
| `00` | ADD (address calculation for LW/SW) |
| `01` | SUB (BEQ comparison) |
| `10` | R-type; decode `funct` |
| `11` | Reserved/unsupported |

| Instruction | reg_dst | alu_src | mem_to_reg | reg_write | mem_read | mem_write | branch | alu_op |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| R-type | 1 | 0 | 0 | 1 | 0 | 0 | 0 | 10 |
| LW | 0 | 1 | 1 | 1 | 1 | 0 | 0 | 00 |
| SW | X | 1 | X | 0 | 0 | 1 | 0 | 00 |
| BEQ | X | 0 | X | 0 | 0 | 0 | 1 | 01 |

Với opcode/funct không được hỗ trợ, phải dùng giá trị mặc định an toàn: `reg_write=0`, `mem_write=0`, `mem_read=0`, `branch=0`. Không được làm thay đổi trạng thái kiến trúc ngoài dự kiến.

## 5. Giao diện port bắt buộc của từng module

Tên, hướng và độ rộng các port dưới đây là bắt buộc. Thứ tự khai báo port có thể khác, nhưng tên port, hướng tín hiệu và độ rộng phải khớp.

### 5.1. Module PC

```verilog
module PC(
    input  wire        clk,
    input  wire        reset,
    input  wire [31:0] pc_next,
    output reg  [31:0] pc_current
);
```

Synchronous active-high reset sets `pc_current` to zero. Otherwise, update to `pc_next` on `posedge clk`.

### 5.2. Module Instruction_Memory

```verilog
module Instruction_Memory(
    input  wire [31:0] address,
    output wire [31:0] instruction
);
```

Combinational read. 256 words x 32-bit. Word index is `address[9:2]`. Initialization method/file path must be agreed with the simulator setup; do not hardcode a machine-specific absolute path.

### 5.3. Module Sign_Extend

```verilog
module Sign_Extend(
    input  wire [15:0] immediate,
    output wire [31:0] sign_extended
);
```

Sign-extend bit 15 into bits `[31:16]`.

### 5.4. Module Adder

```verilog
module Adder(
    input  wire [31:0] input_a,
    input  wire [31:0] input_b,
    output wire [31:0] sum
);
```

Combinational 32-bit addition. Used for `PC+4` and branch target addition.

### 5.5. Module Branch_Unit

```verilog
module Branch_Unit(
    input  wire        branch,
    input  wire        zero,
    input  wire [31:0] pc_plus4,
    input  wire [31:0] sign_extended,
    output wire        pc_src,
    output wire [31:0] branch_target
);
```

`pc_src = branch & zero`.
`branch_target = pc_plus4 + (sign_extended << 2)`.
This module does not compare register operands.

### 5.6. Module Register_File

```verilog
module Register_File(
    input  wire        clk,
    input  wire        reset,
    input  wire        reg_write,
    input  wire [4:0]  read_reg1,
    input  wire [4:0]  read_reg2,
    input  wire [4:0]  write_reg,
    input  wire [31:0] write_data,
    output wire [31:0] read_data1,
    output wire [31:0] read_data2
);
```

Two combinational read ports, one synchronous write port. Register zero always reads zero and ignores writes.

### 5.7. Module ALU

```verilog
module ALU(
    input  wire [31:0] operand_a,
    input  wire [31:0] operand_b,
    input  wire [3:0]  alu_control,
    output reg  [31:0] alu_result,
    output wire        zero
);
```

Supports ADD, SUB, AND, OR and signed SLT. `zero = (alu_result == 0)`. Reserved control codes produce a safe deterministic result and must not infer a latch.

### 5.8. Module Control_Unit

```verilog
module Control_Unit(
    input  wire [5:0] opcode,
    output reg        reg_dst,
    output reg        alu_src,
    output reg        mem_to_reg,
    output reg        reg_write,
    output reg        mem_read,
    output reg        mem_write,
    output reg        branch,
    output reg  [1:0] alu_op
);
```

Combinational decode. All outputs must receive defaults before opcode decoding. Unsupported opcode disables all writes and branch.

### 5.9. Module ALU_Control

```verilog
module ALU_Control(
    input  wire [1:0] alu_op,
    input  wire [5:0] funct,
    output reg  [3:0] alu_control
);
```

Maps `alu_op` and `funct` to the ALU operation encoding in Section 3. Unsupported combinations output `4'b1111`.

### 5.10. Module Data_Memory

```verilog
module Data_Memory(
    input  wire        clk,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [31:0] address,
    input  wire [31:0] write_data,
    output wire [31:0] read_data
);
```

256 words x 32-bit. Combinational read; synchronous write on `posedge clk`. Word index is `address[9:2]`. Only word accesses are supported. For this project, an unaligned read (`address[1:0] != 2'b00`) returns `32'b0`, and an unaligned write is ignored. The same behavior must be tested.

### 5.11. Module MIPS_Top

```verilog
module MIPS_Top(
    input  wire        clk,
    input  wire        reset,
    output wire [31:0] pc_current,
    output wire [31:0] instruction
);
```

Top-level integration only: instantiate and connect the modules. Do not duplicate the internal behavior of submodules inside `MIPS_Top`. Additional debug outputs require agreement before changing this contract.

## 6. Quy tắc kết nối Datapath

- R-type destination: `rd`; second ALU operand: register `rt`; writeback: ALU result.
- LW effective address: `read_data1 + sign_extended`; writeback: Data Memory read data to `rt`.
- SW effective address: `read_data1 + sign_extended`; store `read_data2`.
- BEQ ALU operands: `read_data1` and `read_data2`; ALU operation SUB.
- Branch target uses `PC+4`, not current PC.
- Branch decision is `branch AND zero`.

## 7. Khởi tạo bộ nhớ

Use relative paths or simulator project configuration. Never commit machine-specific absolute paths. Keep sample memory images under `program/`. Document the simulator working directory and `$readmemh` setup in `docs/simulation_guide.md`.

## 8. Quy trình thay đổi quy chuẩn

Mọi thay đổi liên quan đến port module, độ rộng tín hiệu, mã điều khiển, dung lượng bộ nhớ, quy ước reset hoặc phạm vi tập lệnh đều phải:
1. An Issue describing the reason.
2. Approval from all affected module owners and the integration owner.
3. Updating this document before or in the same PR as RTL changes.
4. Updating affected testbenches.
