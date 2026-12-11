# ĐỀ CƯƠNG THUYẾT TRÌNH – MIPS 32-BIT SINGLE-CYCLE

Tài liệu hỗ trợ nhóm xây dựng slide và phân chia phần trình bày. Nội dung bám theo RTL trong `src/`, interface contract tại `docs/module_interface.md`, và kết quả mô phỏng hiện có. Không mô tả những chức năng chưa được triển khai.

## 1. Cấu trúc slide đề xuất

| Slide | Nội dung chính | Điểm cần trình bày |
|---:|---|---|
| 1 | Tên đề tài và thành viên | MIPS 32-bit Single-Cycle CPU, Verilog HDL |
| 2 | Mục tiêu và phạm vi | 8 lệnh: ADD, SUB, AND, OR, SLT, LW, SW, BEQ; J-type chỉ lý thuyết |
| 3 | Tổng quan kiến trúc | 11 module RTL; phân biệt Datapath và Control Path |
| 4 | Datapath tổng thể | PC, Instruction Memory, Register File, Sign Extend, ALU, Data Memory, Writeback |
| 5 | Control Unit và ALU Control | Opcode decode, ALUOp, funct và các control signals |
| 6 | Luồng thực thi R-type | Ví dụ ADD: đọc rs/rt, chọn rd, ALU, writeback |
| 7 | Luồng thực thi LW/SW | Tính effective address bằng base + sign-extended immediate; đọc/ghi Data Memory |
| 8 | Luồng thực thi BEQ | Subtract, zero flag, branch decision, branch target dùng PC+4 |
| 9 | Mô phỏng và kiểm thử | 14 testbench; kiểm thử module, edge cases và CPU integration |
| 10 | Kết quả và waveform | Chương trình mẫu, negative immediate, backward branch; trích hình VCD mở bằng GTKWave |
| 11 | Giới hạn và kết luận | Directed simulation; chưa có formal verification, timing/area, FPGA validation; nhắc lại đúng scope |

## 2. Sơ đồ Datapath

Sơ đồ dưới đây mô tả các đường dữ liệu chính. Khi đưa vào slide, nên dùng bản vẽ vector hoặc công cụ vẽ sơ đồ để bố trí các MUX rõ ràng; không nên chụp nguyên khối code Mermaid làm hình cuối cùng.

```mermaid
flowchart LR
    PC[PC] --> IM[Instruction Memory]
    PC --> A4[Adder: PC + 4]
    IM --> DEC[Instruction fields]
    DEC --> RF[Register File]
    RF -->|Read data 1| ALU[ALU]
    RF -->|Read data 2| MUXB[ALUSrc MUX]
    DEC --> SE[Sign Extend]
    SE --> MUXB
    MUXB --> ALU
    ALU -->|Address / ALU result| DM[Data Memory]
    RF -->|Write data for SW| DM
    DM -->|Read data| MUXW[MemToReg MUX]
    ALU -->|ALU result| MUXW
    MUXW -->|Write back| RF
    SE --> SHIFT[Shift left 2]
    SHIFT --> ADDB[Branch Adder]
    A4 --> ADDB
    A4 --> NPC[Next PC MUX]
    ADDB --> NPC
    ALU -->|zero| BR[Branch decision]
    DEC -->|branch control| BR
    BR --> NPC
    NPC --> PC
```

**Giải thích khi thuyết trình:**

- Instruction Memory và Register File có đường đọc tổ hợp.
- ALU nhận toán hạng thứ hai từ MUX: dữ liệu thanh ghi hoặc immediate đã sign-extend.
- LW chọn dữ liệu Data Memory để writeback; R-type chọn kết quả ALU.
- SW dùng giá trị đọc từ `rt` làm write data.
- BEQ sử dụng `zero` của ALU và tín hiệu `branch`; PC được cập nhật ở cạnh lên clock.

## 3. Sơ đồ Control Path

```mermaid
flowchart TD
    OP[Instruction opcode] --> CU[Control Unit]
    CU --> SIG[Main control signals]
    SIG --> MUX[Datapath MUX controls]
    SIG --> RFWE[Register write enable]
    SIG --> MEM[Data Memory read/write]
    SIG --> BR[Branch enable]
    CU --> AOP[ALUOp]
    FN[Instruction funct] --> AC[ALU Control]
    AOP --> AC
    AC --> ALUCTRL[ALU control]
    ALUCTRL --> ALU[ALU]
    ALU --> ZERO[Zero flag]
    ZERO --> BR
    BR --> PCSEL[Next PC selection]
```

| Instruction | reg_dst | alu_src | mem_to_reg | reg_write | mem_read | mem_write | branch | alu_op |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| R-type | 1 | 0 | 0 | 1 | 0 | 0 | 0 | 10 |
| LW | 0 | 1 | 1 | 1 | 1 | 0 | 0 | 00 |
| SW | X | 1 | X | 0 | 0 | 1 | 0 | 00 |
| BEQ | X | 0 | X | 0 | 0 | 0 | 1 | 01 |

`X` là don't-care tại MUX không được sử dụng cho instruction đó; RTL hiện gán giá trị xác định cho các tín hiệu này.

## 4. Kịch bản trình bày từng nhóm instruction

### R-type – ví dụ ADD

1. PC đưa địa chỉ đến Instruction Memory; lệnh được đọc.
2. Control Unit nhận opcode R-type, đặt `reg_dst=1`, `reg_write=1`, `alu_op=10`.
3. Register File đọc `rs` và `rt`; ALU Control giải mã `funct=100000` thành ADD.
4. ALU tính tổng; MUX writeback chọn kết quả ALU.
5. Tại cạnh lên clock, kết quả được ghi vào `rd`; PC nhận `PC+4`.

### LW/SW – ví dụ LW

1. Control Unit đặt `alu_src=1`; immediate 16-bit được sign-extend.
2. ALU tính effective address = giá trị base từ `rs` + immediate đã mở rộng dấu.
3. Với LW, `mem_read=1`; Data Memory đọc tổ hợp.
4. MUX writeback chọn dữ liệu đọc từ Data Memory; `reg_write=1` ghi về `rt` tại cạnh lên clock.

Với SW, `mem_write=1`; Data Memory ghi dữ liệu từ `rt` tại cạnh lên clock và không ghi Register File.

### BEQ – ví dụ nhánh lùi

1. ALU nhận hai giá trị từ `rs` và `rt`, thực hiện SUB.
2. Nếu hai giá trị bằng nhau, `zero=1`; kết hợp với `branch=1` tạo `branch_taken=1`.
3. Branch target = `PC+4 + (sign_extended_immediate << 2)`.
4. Nếu taken, MUX PC chọn branch target; nếu not-taken, chọn `PC+4`.
5. PC chỉ cập nhật tại cạnh lên clock.

## 5. Minh chứng mô phỏng nên đưa vào slide

Dùng waveform artifact được sinh từ CI trên nhánh `main`, Run #67:

- [CPU integration waveform](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48740326025/artifacts/16498496940)
- [Addressing and backward-branch waveform](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48740326025/artifacts/16498486860)
- [Sample-program waveform](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48740326025/artifacts/16498737740)

Khi mở bằng GTKWave, nên chụp riêng ba nhóm tín hiệu:

1. **Fetch/PC:** `clk`, `reset`, `pc_out`, `instruction`.
2. **Datapath/Writeback:** `read_data1`, `read_data2`, `alu_result`, `zero`, `reg_write`, `write_reg`, `write_data`.
3. **Memory/Branch:** `mem_read`, `mem_write`, `branch`, `branch_taken`, `branch_target`, `pc_plus4`, `next_pc`.

Các tín hiệu nằm trong hierarchy của instance `dut`; tên đầy đủ trong GTKWave có thể có tiền tố như `dut.u_alu.alu_result`. Chỉ sử dụng ảnh chụp trực tiếp từ GTKWave của artifact thực tế.

## 6. Kết luận cần nói rõ

- Thiết kế hiện thực đúng phạm vi 8 instruction được giao, trên datapath 32-bit single-cycle.
- Bộ test hiện có 14 testbench; CI Run #67 trên `main` hoàn thành Success.
- Đã kiểm tra các trường hợp trọng tâm: signed SLT, LW/SW immediate âm, BEQ taken/not-taken, backward branch và bảo vệ `$zero`.
- Kết quả hiện tại là directed simulation; không được tuyên bố đã formal verify, tối ưu timing/area hoặc xác nhận hoạt động trên FPGA/ASIC.
- J-type chỉ được trình bày lý thuyết, không hiện thực.

## 7. Lưu ý trước khi nộp slide

- Dùng cùng tên module, port và control signals với `docs/module_interface.md`.
- Không mô tả IF/ID/EX/MEM/WB như năm chu kỳ clock riêng; đây là các giai đoạn logic nằm trong một chu kỳ của Single-Cycle CPU.
- Không gọi thiết kế là pipelined CPU.
- Không tuyên bố J-type đã chạy được.
- Phân biệt rõ waveform artifact là file VCD; ảnh chụp GTKWave là minh chứng trực quan được nhóm tự trích xuất từ file đó.
