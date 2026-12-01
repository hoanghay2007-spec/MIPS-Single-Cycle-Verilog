# CONTRIBUTING — Quy định đóng góp code và quy trình Git

## 1. Nguyên tắc bắt buộc

- Nhánh `main` chỉ chứa code đã được review và tích hợp.
- Không commit trực tiếp lên `main`.
- Mỗi nhánh và Pull Request chỉ nên tập trung vào một nhiệm vụ hoặc chức năng.
- Không chỉnh sửa module do thành viên khác phụ trách khi chưa trao đổi và được đồng ý.
- Không tự ý thay đổi quy ước port của module.
- Biên dịch thành công chưa đủ; phải chạy Testbench của module.

## 2. Quy tắc đặt tên branch

Sử dụng branch được phân công:

- Hằng: `feature/alu`
- Dương: `feature/control`
- Đanh: `feature/integration`
- Chanh: `feature/instruction-fetch`
- Bảo: `feature/memory`

For separate fixes, use `fix/<short-description>`. Documentation-only work uses `docs/<short-description>`.

## 3. Bắt đầu công việc

Nếu branch được giao chưa tồn tại, tạo và push branch lên GitHub một lần:

```bash
git checkout main
git pull origin main
git checkout -b feature/<assigned-branch>
git push -u origin feature/<assigned-branch>
```

Nếu branch đã tồn tại, chuyển sang branch đó và cập nhật thay đổi mới nhất từ `main`:

```bash
git checkout main
git pull origin main
git checkout feature/<assigned-branch>
git merge main
```

## 4. Quy tắc viết commit message

Sử dụng một trong các tiền tố sau:

- `feat:` thêm chức năng RTL mới
- `fix:` sửa lỗi
- `test:` thêm hoặc sửa Testbench
- `docs:` cập nhật tài liệu
- `refactor:` tổ chức lại code nhưng không thay đổi chức năng
- `chore:` bảo trì repository hoặc cấu hình

Examples:

```bash
git commit -m "feat: implement signed SLT operation"
git commit -m "test: cover BEQ taken and not-taken cases"
git commit -m "fix: correct sign extension for negative immediate"
```

## 5. Trước khi push

```bash
git status
git diff --check
```

Kiểm tra `git diff` để chắc chắn không đưa nhầm file không liên quan vào commit. Sau đó:

```bash
git add <your-owned-files>
git commit -m "type: concise description"
git push
```

Ưu tiên `git add <đường_dẫn_file>` thay vì `git add .` nếu Workspace đang mở nhiều repository cùng lúc.

## 6. Quy định Pull Request

- Create PR from your feature branch to `main`.
- Describe behavior changed and files touched.
- State simulator and testbench result.
- Identify any interface change explicitly.
- Link relevant Issue if one exists.
- Wait for review and approval before merge.

## 7. Xử lý xung đột và thay đổi giao diện module

Khi xảy ra merge conflict, không chọn "ours" hoặc "theirs" một cách máy móc. Hãy so sánh logic dự kiến và trao đổi với người phụ trách các module bị ảnh hưởng.

Nếu cần thay đổi port hoặc mã hóa tín hiệu điều khiển:
1. Tạo Issue mô tả đề xuất thay đổi.
2. Get approval from all affected owners.
3. Cập nhật `docs/module_interface.md` và/hoặc `docs/control_signals.md`.
4. Cập nhật đồng bộ tất cả module và Testbench liên quan.
5. Tích hợp thông qua Pull Request.

## 8. Quy ước viết code

- Giữ nguyên tên module và port theo tài liệu quy chuẩn.
- Khai báo độ rộng bit rõ ràng.
- Dùng nonblocking assignment (`<=`) cho logic tuần tự.
- Dùng blocking assignment (`=`) trong khối logic tổ hợp.
- Gán giá trị đầy đủ cho các nhánh logic tổ hợp để tránh suy diễn latch ngoài ý muốn.
- Viết comment cho logic khó hiểu, không cần chú thích mọi dòng.
- Lệnh không được hỗ trợ không được phép vô tình ghi vào Register File hoặc Data Memory.
