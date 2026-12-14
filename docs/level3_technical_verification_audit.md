# LEVEL 3 – TECHNICAL AUDIT & VERIFICATION AUDIT

## 1. Mục tiêu và phạm vi

Tài liệu ghi nhận kết quả rà soát kỹ thuật (Technical Audit) và rà soát kiểm chứng (Verification Audit) trên nhánh `main` tại commit:

`f32151137ac89273e1b20d9547e782595c8ab015`

Nội dung audit được đối chiếu với code hiện tại; thay đổi `effective_reg_write` trong working tree dùng kết quả `alu_control` thay vì duplicate danh sách funct. Bằng chứng CI bên dưới thuộc commit HEAD `f321511…`; sau khi thay đổi working tree cần một workflow run mới để xác nhận.

Phạm vi được giới hạn theo đồ án MIPS 32-bit Single-Cycle:

- R-type: ADD, SUB, AND, OR, SLT.
- I-type: LW, SW, BEQ.
- J-type chỉ trình bày lý thuyết, không hiện thực.
- Không mở rộng sang Pipeline, Hazard, J/JR/JAL, byte/halfword access, Exception hoặc Interrupt.

Đây là rà soát mã nguồn và directed simulation hiện có. Kết quả không được hiểu là formal verification, chứng minh toán học toàn bộ thiết kế hoặc xác nhận timing/area trên FPGA/ASIC.

## 2. Technical Audit – rà soát RTL

### 2.1. Kiểm tra kiến trúc và kết nối module

| Hạng mục | Kết quả rà soát | Nhận xét |
|---|---|---|
| PC | Đạt theo interface | Reset đồng bộ active-high; cập nhật `next_pc` tại `posedge clk`. |
| Instruction Memory | Đạt theo interface | Đọc tổ hợp; dùng `address[9:2]` làm word index; từ chối địa chỉ không căn chỉnh hoặc ngoài vùng 1 KiB. |
| Sign_Extend | Đạt | Mở rộng bit dấu `immediate[15]` lên 32-bit. |
| Adder | Đạt | Cộng 32-bit tổ hợp; overflow được giữ theo wraparound 32-bit. |
| Branch_Unit | Đạt | `branch_taken = branch & zero`; đích nhánh dùng `PC+4 + (sign_extended_imm << 2)`. |
| Register_File | Đạt, có lựa chọn reset mở rộng | Hai cổng đọc tổ hợp, một cổng ghi đồng bộ; chặn ghi và luôn đọc 0 tại `$zero`. Reset hiện xóa 32 thanh ghi theo lựa chọn triển khai đã ghi trong contract. |
| ALU | Đạt | Đủ ADD, SUB, AND, OR và signed SLT; có default xác định, không suy luận latch. |
| Control_Unit | Đạt | Giải mã 4 nhóm opcode được hỗ trợ; default vô hiệu hóa các side effect. |
| ALU_Control | Đạt | Ánh xạ đúng các funct được hỗ trợ; tổ hợp không hợp lệ trả `1111`. |
| Data_Memory | Đạt theo contract | Đọc tổ hợp, ghi đồng bộ; kiểm tra word alignment và vùng địa chỉ 0–1020 byte. |
| MIPS_Top | Đạt theo cấu trúc tích hợp | Kết nối các module; `effective_reg_write = reg_write && (alu_control != 4'b1111)` chặn ghi với R-type funct không hỗ trợ mà không duplicate danh sách funct. |

### 2.2. Datapath và Control Path

Các đường dữ liệu chính được đối chiếu với `docs/module_interface.md` và `docs/control_signals.md`:

- R-type: đọc `rs/rt`, chọn `rd`, ALU nhận hai toán hạng từ Register File và writeback kết quả ALU.
- LW: ALU cộng base với immediate đã sign-extend; Data Memory đọc tổ hợp; dữ liệu bộ nhớ được ghi về `rt`.
- SW: ALU tính địa chỉ hiệu dụng; dữ liệu từ `rt` được ghi vào Data Memory tại cạnh lên clock.
- BEQ: ALU thực hiện phép trừ; `zero` kết hợp với `branch` để quyết định chọn branch target hay `PC+4`.
- Branch target lấy `PC+4`, không lấy PC hiện tại.

### 2.3. Kiểm tra trường hợp biên và an toàn

| Trường hợp | Hành vi RTL được xác nhận |
|---|---|
| Unsupported opcode | Main Control đưa các tín hiệu ghi/đọc bộ nhớ và branch về 0. |
| Unsupported R-type funct | ALU_Control trả mã reserved; `effective_reg_write` kiểm tra `alu_control != 4'b1111` rồi ngăn ghi Register File. |
| `$zero` | Đọc luôn bằng 0; lệnh ghi vào thanh ghi 0 bị bỏ qua. |
| Negative immediate | Sign extension giữ đúng biểu diễn bù 2; phép cộng địa chỉ dùng 32-bit. |
| Negative branch displacement | Dịch trái 2 bit trên giá trị sign-extended tạo offset nhánh lùi theo bù 2. |
| Unaligned memory address | Data Memory trả 0 khi đọc và bỏ qua thao tác ghi. |
| Out-of-range memory address | Data Memory và Instruction Memory không alias về word hợp lệ. |
| 32-bit overflow | Các phép cộng/trừ giữ 32 bit thấp, phù hợp với datapath 32-bit của thiết kế. |

### 2.4. Kết luận Technical Audit

**Không phát hiện lỗi chức năng RTL có thể tái hiện từ việc đọc các module trong phạm vi rà soát này.** Vì vậy, đợt này không tự ý sửa RTL hoặc thay đổi module interface. Đây là kết luận dựa trên code review và bộ test hiện tại, không phải khẳng định thiết kế đúng với mọi đầu vào.

Các giới hạn cần giữ rõ trong báo cáo:

1. Memory khởi tạo bằng `$readmemh` và đường dẫn tương đối `program/...`; chạy simulator từ thư mục gốc repository.
2. Register File hiện được reset đồng bộ và xóa toàn bộ 32 thanh ghi. Đây là lựa chọn triển khai được ghi trong interface hiện tại; cần giữ nhất quán giữa code và thuyết minh.
3. Data Memory không có reset port; nội dung ban đầu được thiết lập trong khối `initial` và file khởi tạo.
4. Chưa có đánh giá synthesis, static timing analysis, maximum clock frequency, area hoặc FPGA hardware validation.
5. `zero` của ALU phản ánh kết quả ALU bằng 0; trong CPU hiện tại chỉ được dùng làm điều kiện BEQ khi `branch` được bật.

## 3. Verification Audit – rà soát testbench và CI

### 3.1. Danh sách kiểm thử

Workflow `.github/workflows/verilog-ci.yml` hiện biên dịch và chạy **14 testbench**:

| Testbench | Trọng tâm kiểm thử |
|---|---|
| PC_Testbench | Reset đồng bộ, cập nhật PC, nhánh tiến/lùi, wraparound |
| Adder_Testbench | PC+4, cộng offset dương/âm, wraparound |
| Sign_Extend_Testbench | Immediate 0, dương, âm và biên 16-bit |
| Branch_Testbench | Bốn tổ hợp branch/zero, nhánh tiến/lùi, offset 0 và biên |
| Instruction_Memory_Testbench | Đọc word, word cuối, unaligned và out-of-range |
| Register_File_Testbench | Reset, hai cổng đọc, RegWrite và bảo vệ `$zero` |
| Data_Memory_Testbench | Đọc/ghi, unaligned, word cuối và out-of-range |
| Control_Testbench | Opcode hỗ trợ/không hỗ trợ, X/Z và sweep đủ 64 opcode |
| ALU_Control_Testbench | Các funct hỗ trợ và mã điều khiển reserved |
| ALU_Testbench | 5 phép toán, signed SLT, zero flag, wraparound |
| Edge_Cases_Testbench | Kết hợp các trường hợp biên và side effect của instruction không hỗ trợ |
| MIPS_Testbench | Kiểm thử tích hợp CPU, 5 R-type, LW/SW, BEQ taken/not-taken |
| MIPS_Addressing_Testbench | LW/SW immediate âm, đọc lại dữ liệu và BEQ nhánh lùi |
| MIPS_SampleProgram_Testbench | Chạy chương trình mẫu, kiểm tra PC, register/memory và 13 instruction thực thi |

### 3.2. Chất lượng assertion và lấy mẫu

- Các testbench có dùng so sánh case inequality (`!==`) ở những điểm kiểm tra quan trọng để phát hiện cả X/Z.
- Testbench tích hợp lấy mẫu PC và instruction trước cạnh lên; sau cạnh lên và delay nhỏ, kiểm tra PC kế tiếp và trạng thái đã commit. Cách lấy mẫu này tránh đọc nhầm instruction kế tiếp cùng kết quả của instruction trước.
- Các testbench CPU kiểm tra kết quả kiến trúc sau instruction, thay vì chỉ quan sát tín hiệu tổ hợp.
- Control Unit có sweep toàn bộ 64 giá trị opcode, tăng độ bao phủ so với chỉ kiểm tra bốn opcode hợp lệ.
- Testbench có hierarchical access để nạp fixture và quan sát trạng thái nội bộ. Đây là phương pháp tạo stimulus/kiểm tra trong mô phỏng, không phải giao diện phần cứng của CPU.

### 3.3. Bằng chứng CI hiện có

Lần chạy CI trên `main`:

- Workflow run: [Verilog Simulation – Run #74](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48744341964)
- Commit: `f32151137ac89273e1b20d9547e782595c8ab015`
- Kết quả: **Success**.
- Job `simulate`: completed / success.
- Bước compile và run toàn bộ testbench: success.
- Ba bước upload waveform: success.

Waveform artifacts của lần chạy trên `main`:

- [CPU integration waveform](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48744341964/artifacts/16499583625)
- [Addressing and backward-branch waveform](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48744341964/artifacts/16499054587)
- [Sample-program waveform](https://github.com/hoanghay2007-spec/MIPS-Single-Cycle-Verilog/actions/runs/48744341964/artifacts/16499623312)

### 3.4. Cảnh báo và giới hạn verification

1. Icarus Verilog phát cảnh báo `$readmemh: Not enough words in the file for the requested range [0:255]` do file memory image ngắn hơn độ sâu mảng. RTL khởi tạo các word về 0 trước khi nạp file; cảnh báo không làm lần CI #74 thất bại. Không được mô tả log là hoàn toàn không có warning.
2. Directed simulation chỉ xác nhận các trường hợp được đưa vào testbench; chưa thay thế formal verification hoặc random constrained testing.
3. Chưa có assertion bao phủ toàn bộ trạng thái kiến trúc cho mọi chuỗi instruction.
4. Testbench hiện dựa vào tên instance nội bộ như `dut.u_regfile` và `dut.u_dmem`; đổi tên instance có thể làm testbench hỏng dù logic RTL không đổi.
5. Waveform artifact được upload thành công, nhưng việc lựa chọn tín hiệu, chú thích và chụp hình GTKWave để đưa vào báo cáo vẫn là bước biên tập minh chứng riêng.

## 4. Các điểm chuyển tiếp sang phần tiếp theo

Các mục sau được ghi nhận nhưng **không thay đổi trong PR Technical/Verification Audit này**, để tách đúng phạm vi công việc:

- **Report Audit:** rà soát tính nhất quán giữa README, simulation guide, test results và Chương 5; cập nhật danh sách 14 testbench và kiểm tra các liên kết artifact còn trỏ đến lần chạy cũ.
- **Presentation:** xây dựng sơ đồ Datapath/Control Path và kịch bản trình bày dựa trên đúng RTL hiện tại.
- **Final CI:** chạy lại toàn bộ CI trên nhánh chuẩn bị nộp và kiểm tra trạng thái repository sau khi hoàn thiện các phần còn lại.

## 5. Kết luận

Tại commit được rà soát, cấu trúc 11 module, các đường datapath/control chính và bộ test 14 testbench phù hợp với phạm vi MIPS 32-bit Single-Cycle đã thống nhất. CI trên `main` đạt Success. Không có thay đổi RTL được thực hiện trong đợt audit này vì chưa xác định được lỗi chức năng cần sửa.

**Trạng thái:** Technical Audit – hoàn tất; Verification Audit – hoàn tất trên cơ sở code review và directed simulation hiện có; các giới hạn và hạng mục chưa kiểm chứng được nêu rõ ở trên.
