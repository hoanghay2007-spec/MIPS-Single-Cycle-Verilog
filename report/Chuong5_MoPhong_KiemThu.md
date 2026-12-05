# CHƯƠNG 5: MÔ PHỎNG, KIỂM THỬ VÀ ĐÁNH GIÁ HỆ THỐNG

## 5.1. Công cụ và môi trường mô phỏng
* **Công cụ mô phỏng:** [CHỜ NHÓM CHỐT: ModelSim / QuestaSim – Phiên bản: ...]
* **Ngôn ngữ thiết kế và kiểm thử:** Verilog HDL.
* **Thư mục làm việc (Working Directory):** Thư mục gốc của repository (`MIPS-Single-Cycle-Verilog/`), sử dụng đường dẫn tương đối cho các file khởi tạo bộ nhớ (`program/test_program.mem`, `program/data_init.mem`) để đảm bảo tính đồng nhất trên mọi máy tính.
* **Cấu hình phần cứng kiểm thử:**
  * Kiến trúc MIPS 32-bit Single-Cycle (mỗi lệnh hoàn thành trong 1 chu kỳ clock).
  * Dung lượng bộ nhớ: Instruction Memory (256 x 32-bit), Data Memory (256 x 32-bit), Register File (32 x 32-bit).
  * Quy ước đồng bộ: `clk` tác động cạnh lên (`posedge clk`), `reset` đồng bộ mức cao (`active-high`); đọc bộ nhớ và thanh ghi là logic tổ hợp, ghi là logic tuần tự.

## 5.2. Quy trình tích hợp, biên dịch và mô phỏng
Quy trình kiểm thử toàn hệ thống CPU `MIPS_Top` được thực hiện qua 5 bước:
1. **Tiếp nhận và kiểm tra giao diện module:** Rà soát 10 module con (`PC`, `Instruction_Memory`, `Sign_Extend`, `Adder`, `Branch_Unit`, `Register_File`, `ALU`, `Control_Unit`, `ALU_Control`, `Data_Memory`) đảm bảo khớp tên port, hướng tín hiệu và độ rộng bit theo tài liệu `docs/module_interface.md`.
2. **Tích hợp hệ thống (`src/MIPS_Top.v`):** Khởi tạo và kết nối toàn bộ 10 module con cùng 4 bộ MUX Datapath (chọn thanh ghi đích, chọn toán hạng B của ALU, chọn địa chỉ `pc_next`, chọn dữ liệu ghi ngược `write_data`).
3. **Biên dịch mã nguồn:** Biên dịch toàn bộ 11 file RTL trong `src/` và file `testbench/MIPS_Testbench.v`.
4. **Chạy mô phỏng:** Khởi tạo xung nhịp `clk`, kích hoạt `reset = 1` để đưa CPU về trạng thái ban đầu, sau đó thả `reset = 0` cho CPU thực thi liên tục chương trình mẫu trong `program/test_program.mem`.
5. **Quan sát waveform và đối chiếu:** Lấy mẫu trạng thái sau cạnh lên `clk` để tránh race condition; kiểm tra các tín hiệu trọng tâm và so sánh với giá trị mong đợi.

## 5.3. Thiết kế kịch bản kiểm thử và chương trình mẫu

### 5.3.1. Các nhóm kịch bản kiểm thử bắt buộc
Để chứng minh CPU hoạt động chính xác trên toàn bộ phạm vi tập lệnh 8 lệnh (`ADD`, `SUB`, `AND`, `OR`, `SLT`, `LW`, `SW`, `BEQ`), chương trình kiểm thử được thiết kế phủ đủ 8 nhóm kịch bản:

| STT | Nhóm kiểm thử | Mục tiêu kiểm tra | Tiêu chí đạt |
| :---: | :--- | :--- | :--- |
| 1 | **Reset** | Khởi tạo trạng thái ban đầu của CPU | `PC = 0x00000000`, các thanh ghi về `0` |
| 2 | **LW** | Đọc dữ liệu từ Data Memory vào thanh ghi | Thanh ghi đích nhận đúng giá trị ô nhớ |
| 3 | **Negative Immediate** | Dùng offset âm trong lệnh `LW` | `Sign_Extend` mở rộng dấu 16-bit sang 32-bit chính xác |
| 4 | **R-type** | Thực thi đủ 5 lệnh `ADD`, `SUB`, `AND`, `OR`, `SLT` (có dấu) | ALU tính đúng và ghi đúng vào thanh ghi đích `rd` |
| 5 | **Bảo vệ `$zero`** | Thử ghi giá trị khác 0 vào thanh ghi `$0` | Giá trị `$zero` luôn duy trì bằng `0` |
| 6 | **SW** | Ghi dữ liệu từ thanh ghi xuống Data Memory | Ô nhớ đích lưu đúng giá trị |
| 7 | **BEQ – Not Taken** | So sánh 2 thanh ghi khác nhau (`zero = 0`) | Không rẽ nhánh, `PC` tăng tuần tự `PC + 4` |
| 8 | **BEQ – Taken** | So sánh 2 thanh ghi bằng nhau (`zero = 1`) | Rẽ nhánh thành công tới `Branch_Target`, bỏ qua lệnh kế tiếp |

### 5.3.2. Dữ liệu khởi tạo và chương trình kiểm thử mẫu
* **Dữ liệu khởi tạo Data Memory (`program/data_init.mem`):**
  * `Mem[0x00] = 0x00000008` (8)
  * `Mem[0x04] = 0x00000005` (5)
  * `Mem[0x08] = 0xFFFFFFFD` (-3 ở dạng bù 2)

* **Chương trình kiểm thử (`program/test_program.mem`) và giá trị mong đợi:**

| Chu kỳ | PC (Hex) | Mã máy (Hex) | Lệnh Assembly | Kịch bản | Kết quả mong đợi | Kết quả thực tế | Trạng thái |
| :---: | :---: | :---: | :--- | :--- | :--- | :--- | :---: |
| 0 | — | — | `reset = 1` | Reset | `PC = 0x00000000` | *[Đợi mô phỏng]* | *[Đợi]* |
| 1 | `0x00` | `8C080000` | `LW $t0, 0($zero)` | LW | `$t0 = 8` (`0x00000008`) | *[Đợi mô phỏng]* | *[Đợi]* |
| 2 | `0x04` | `8D09FFFC` | `LW $t1, -4($t0)` | Negative Imm + LW | `Addr = 4`, `$t1 = 5` (`0x00000005`) | *[Đợi mô phỏng]* | *[Đợi]* |
| 3 | `0x08` | `8C0A0008` | `LW $t2, 8($zero)` | LW (số âm) | `$t2 = -3` (`0xFFFFFFFD`) | *[Đợi mô phỏng]* | *[Đợi]* |
| 4 | `0x0C` | `01095820` | `ADD $t3, $t0, $t1` | R-type (ADD) | `$t3 = 13` (`0x0000000D`) | *[Đợi mô phỏng]* | *[Đợi]* |
| 5 | `0x10` | `01096022` | `SUB $t4, $t0, $t1` | R-type (SUB) | `$t4 = 3` (`0x00000003`) | *[Đợi mô phỏng]* | *[Đợi]* |
| 6 | `0x14` | `01696824` | `AND $t5, $t3, $t1` | R-type (AND) | `$t5 = 5` (`0x00000005`) | *[Đợi mô phỏng]* | *[Đợi]* |
| 7 | `0x18` | `01097025` | `OR $t6, $t0, $t1` | R-type (OR) | `$t6 = 13` (`0x0000000D`) | *[Đợi mô phỏng]* | *[Đợi]* |
| 8 | `0x1C` | `0149782A` | `SLT $t7, $t2, $t1` | R-type (SLT) | `$t7 = 1` (`0x00000001`) | *[Đợi mô phỏng]* | *[Đợi]* |
| 9 | `0x20` | `01090020` | `ADD $zero, $t0, $t1` | Bảo vệ `$zero` | `$zero = 0` (không đổi) | *[Đợi mô phỏng]* | *[Đợi]* |
| 10 | `0x24` | `AC0B000C` | `SW $t3, 12($zero)` | SW | `Mem[0x0C] = 13` (`0x0000000D`) | *[Đợi mô phỏng]* | *[Đợi]* |
| 11 | `0x28` | `11090002` | `BEQ $t0, $t1, 2` | BEQ – Not Taken | `zero = 0`, `PC` kế tiếp = `0x2C` | *[Đợi mô phỏng]* | *[Đợi]* |
| 12 | `0x2C` | `116E0001` | `BEQ $t3, $t6, 1` | BEQ – Taken | `zero = 1`, `PC` kế tiếp = `0x34` | *[Đợi mô phỏng]* | *[Đợi]* |
| — | `0x30` | `016B5822` | `SUB $t3, $t3, $t3` | *(Lệnh bẫy)* | Bị bỏ qua, `$t3` vẫn bằng `13` | *[Đợi mô phỏng]* | *[Đợi]* |
| 13 | `0x34` | `AC0F0010` | `SW $t7, 16($zero)` | Đích nhánh + SW | `Mem[0x10] = 1` (`0x00000001`) | *[Đợi mô phỏng]* | *[Đợi]* |

## 5.4. Kết quả mô phỏng và phân tích waveform
*(Phần này sẽ được bổ sung hình ảnh waveform và phân tích chi tiết sau khi tích hợp đủ 10 module con và chạy mô phỏng trên công cụ nhóm thống nhất — Đợt 12/12).*

### 5.4.1. Phân tích các tín hiệu trọng tâm
Các nhóm tín hiệu sẽ được trích xuất và phân tích trên waveform bao gồm:
* `pc_current`, `instruction` (theo dõi luồng thực thi lệnh).
* Các tín hiệu điều khiển: `reg_dst`, `alu_src`, `mem_to_reg`, `reg_write`, `mem_read`, `mem_write`, `branch`, `alu_op`, `alu_control`.
* Khối tính toán và rẽ nhánh: `alu_result`, `zero`, `pc_src`, `branch_target`.
* Dữ liệu đọc/ghi trên `Register_File` và `Data_Memory`.

### 5.4.2. Hình ảnh waveform minh họa
* `[CHỜ CẬP NHẬT ĐỢT 12/12: Hình 5.1 – Waveform quá trình Reset và nhóm lệnh LW / Negative Immediate]`
* `[CHỜ CẬP NHẬT ĐỢT 12/12: Hình 5.2 – Waveform nhóm lệnh R-type (ADD, SUB, AND, OR, SLT) và bảo vệ $zero]`
* `[CHỜ CẬP NHẬT ĐỢT 12/12: Hình 5.3 – Waveform lệnh SW và rẽ nhánh BEQ (Not Taken / Taken)]`

## 5.5. Đánh giá hệ thống, lỗi phát sinh và hạn chế
* **Mức độ đáp ứng yêu cầu:** `[CHỜ CẬP NHẬT ĐỢT 12/12 sau khi đối chiếu bảng 5.3.2]`
* **Các lỗi phát sinh trong quá trình tích hợp và cách khắc phục:** `[CHỜ CẬP NHẬT ĐỢT 12/12: ghi nhận các lỗi port/timing/logic phát hiện khi ghép 10 module và quá trình phối hợp sửa lỗi]`
* **Hạn chế của kiến trúc hiện tại:**
  * Thiết kế Single-Cycle nên chu kỳ clock bị giới hạn bởi đường dẫn dài nhất (critical path – lệnh `LW`).
  * Chỉ hỗ trợ tập lệnh rút gọn gồm 8 lệnh cơ bản; chưa hỗ trợ lệnh nhảy không điều kiện (`J-type`), truy cập byte/halfword, pipeline hay xử lý ngoại lệ (exception/interrupt).
