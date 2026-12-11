# Kiến trúc MIPS 32-bit Single-Cycle

## 1. Phạm vi hiện thực

Bộ xử lý chỉ hiện thực ADD, SUB, AND, OR, SLT, LW, SW và BEQ. J-type chỉ được trình bày ở phần lý thuyết.

## 2. Nguyên lý thời gian của Single-Cycle

IF, ID, EX, MEM và WB là năm giai đoạn logic khi xử lý lệnh. Tất cả diễn ra trong một chu kỳ clock, không phải năm chu kỳ clock riêng biệt.

## 3. Datapath tổng thể

Sơ đồ dưới đây mô tả các đường dữ liệu và các MUX quan trọng của thiết kế:

```mermaid
flowchart LR
    PC[PC] --> IM[Instruction Memory]
    PC --> A4[Adder: PC + 4]
    IM --> F[Instruction fields]
    F --> CU[Control Unit]
    F --> RF[Register File]
    RF -->|Read data 1| ALU[ALU]
    RF -->|Read data 2| MUXB[ALUSrc MUX]
    F --> SE[Sign Extend]
    SE --> MUXB
    MUXB --> ALU
    ALU -->|Effective address / result| DM[Data Memory]
    RF -->|Store data| DM
    DM -->|Read data| MUXW[MemToReg MUX]
    ALU -->|ALU result| MUXW
    MUXW -->|Write back| RF
    SE --> SH[Shift left 2]
    SH --> AB[Branch Adder]
    A4 --> AB
    A4 --> NPC[Next-PC MUX]
    AB --> NPC
    ALU -->|zero| BU[Branch decision]
    CU -->|branch| BU
    BU --> NPC
    NPC --> PC
    CU -->|control signals| RF
    CU -->|memory controls| DM
    CU -->|ALUSrc / RegDst / MemToReg| MUXB
    CU --> MUXW
```

Luồng dữ liệu theo instruction:

1. **Fetch:** PC cung cấp địa chỉ; Instruction Memory đọc instruction; Adder tính `PC+4`.
2. **Decode:** Control Unit giải mã opcode; Register File đọc `rs` và `rt`; Sign_Extend mở rộng immediate.
3. **Execute:** ALU thực hiện phép toán R-type, tính effective address cho LW/SW hoặc SUB để so sánh BEQ.
4. **Memory:** LW đọc Data Memory; SW ghi giá trị từ cổng đọc `rt` tại cạnh lên clock.
5. **Writeback:** MUX `MemToReg` chọn ALU result hoặc Data Memory read data; Register File ghi vào `rd` (R-type) hoặc `rt` (LW).
6. **Next PC:** MUX chọn `PC+4` hoặc branch target dựa trên `branch AND zero`.

## 4. Control Path

```mermaid
flowchart TD
    OP[Instruction opcode] --> CU[Control Unit]
    CU --> S[Main control signals]
    S --> MUX[Datapath MUX selection]
    S --> RFWE[Register write enable]
    S --> MEM[Data Memory read / write]
    S --> BR[Branch enable]
    CU --> AOP[ALUOp]
    FN[Instruction funct] --> AC[ALU Control]
    AOP --> AC
    AC --> ALUCTRL[ALU control]
    ALUCTRL --> ALU[ALU]
    ALU --> ZERO[Zero flag]
    ZERO --> BR
    BR --> PCSEL[Next-PC selection]
```

| Instruction | reg_dst | alu_src | mem_to_reg | reg_write | mem_read | mem_write | branch | alu_op |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| R-type | 1 | 0 | 0 | 1 | 0 | 0 | 0 | 10 |
| LW | 0 | 1 | 1 | 1 | 1 | 0 | 0 | 00 |
| SW | X | 1 | X | 0 | 0 | 1 | 0 | 00 |
| BEQ | X | 0 | X | 0 | 0 | 0 | 1 | 01 |

`X` là don't-care tại MUX không được sử dụng cho instruction đó; RTL hiện gán giá trị xác định cho các tín hiệu này.

## 5. Xử lý rẽ nhánh

`pc_plus4 = PC + 4`

`branch_target = pc_plus4 + (extended_immediate << 2)`

`branch_taken = branch AND zero`

Nếu BEQ taken, Next-PC MUX chọn `branch_target`; nếu not-taken, chọn `pc_plus4`. Offset immediate được sign-extend trước khi dịch trái 2 bit, vì vậy branch lùi được hỗ trợ.

## 6. Trách nhiệm tích hợp

`MIPS_Top` có nhiệm vụ khởi tạo các module và kết nối tín hiệu. Không viết lại logic bên trong đã được giao cho từng module.
