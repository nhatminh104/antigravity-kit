# antigravity-kit

Bộ cấu hình nhỏ cho Google Antigravity (IDE, App và CLI `agy`) trên **Windows**: giúp AI làm đúng việc hơn, ít sửa đi sửa lại, và không đụng vào những thứ không được đụng.

*A small Antigravity setup for Windows: short working rules, one safety rule, CLI permissions and a few review skills.*

## Có gì trong này

| Phần | Làm gì | Áp dụng cho |
|---|---|---|
| `rules/global/core.md` | Hỏi khi yêu cầu mơ hồ, không đoán API, kiểm tra rồi mới báo xong | IDE, App, CLI |
| `rules/global/ponytail.md` | Viết ít code nhất đủ giải quyết vấn đề | IDE, App, CLI |
| `rules/global/safety.md` | Toàn bộ quy tắc an toàn, trong một file | IDE, App, CLI |
| `settings/` | `agy` hỏi trước khi chạy lệnh; cấm sẵn các lệnh nguy hiểm | Chỉ CLI |
| `skills/` | `ponytail-review`, `ponytail-audit`, `ponytail-debt`, `vet-extension` | IDE, App, CLI |
| `templates/project/` | Mẫu `AGENTS.md` cho từng dự án | Bạn tự chép |

Không có hook, plugin hay MCP nào được cài.

## Cài đặt

Cần Windows 10/11 và PowerShell 5.1 (có sẵn). Mở PowerShell **bình thường**, không phải "Run as administrator".

```powershell
# 1. Xem trước, không ghi gì
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1

# 2. Cài thật (tự sao lưu trước)
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -Apply
```

Thêm `-LinkSkillsForIde` nếu bạn cài skill bằng `npx skills add`. Các skill đó nằm ở `~/.agents/skills`, nơi IDE không đọc.

**Sau khi cài:**
1. Khởi động lại Antigravity và các phiên `agy` đang mở.
2. Trong IDE/App, chọn **Terminal command auto execution → Request Review**. IDE không có file cài đặt nên script không làm thay được.
3. Mở `agy`, nhìn góc dưới bên phải. Nếu thấy chữ `auto` thì nó vẫn đang tự duyệt lệnh: bấm Shift+Tab để đổi.

**Nâng cấp:** chạy lại lệnh cài. Những gì bản mới không còn dùng sẽ được dọn. Các khoá an toàn (`agentMode`, `toolPermission`, `allowNonWorkspaceAccess`) được đặt lại theo bộ kit.

**Gỡ:**
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1          # xem trước
powershell -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1 -Apply
```
Những gì bạn tự thêm hoặc tự đổi được giữ lại. Bản sao lưu nằm ở `~/.gemini/agsetup-backups`.

## Gặp việc gì, dùng gì

| Tình huống | Dùng |
|---|---|
| Bắt đầu một dự án | Chép `templates/project/AGENTS.md` vào gốc dự án và điền lệnh thật |
| Dự án đã có `CLAUDE.md` | Tạo `AGENTS.md` ở gốc, chỉ cần một dòng `@[Project rules](./CLAUDE.md)` |
| Yêu cầu còn mơ hồ, việc lớn | `/plan` |
| Sắp commit | `/ponytail-review` |
| Nhận một repo mới | `/ponytail-audit` |
| Sửa giao diện | `/browser` để AI tự xem kết quả |
| Chat dài | `/compact <điều cần giữ>` |
| AI đi sai hướng | Esc rồi `/rewind` |
| Muốn cài skill, plugin, MCP lạ | `/vet-extension <url>` **trước khi** cài |

Thêm: [thói quen tiết kiệm token](docs/THOI-QUEN-TOKEN.md) · [Antigravity đọc cấu hình từ đâu](docs/PHAN-TICH.md) · [thêm MCP](mcp/README.md)

## An toàn

Script chỉ ghi trong `~/.gemini`. Nó dừng ngay, không thay đổi gì, nếu: chạy bằng quyền admin, đường dẫn dẫn ra ngoài `~/.gemini`, hoặc file cấu hình hiện có bị hỏng.

Với AI, có ba lớp, xếp theo độ chắc chắn:
1. **Windows.** Không mở Antigravity bằng quyền admin thì Windows tự chặn việc sửa hầu hết file hệ thống. Cũng đừng mở nó từ `C:\Windows\System32`; hãy mở từ thư mục dự án.
2. **Bạn đọc lệnh trước khi duyệt.** Đừng bật `Always Proceed` hay `Turbo`.
3. **Rule và danh sách `deny`.** Rule chỉ là lời dặn. `deny` chặn các cách viết quen thuộc (`diskpart`, `reg add`, xoá ổ đĩa, ghi vào `C:\Windows`, force push, tải mã về chạy ngay), nhưng lệnh viết kiểu khác có thể lọt, và nó chỉ có ở CLI.

## Kiểm thử

```powershell
powershell -ExecutionPolicy Bypass -File .\tests\test-permissions.ps1
powershell -ExecutionPolicy Bypass -File .\tests\test-install.ps1     # chạy trong thư mục tạm
```

`test-permissions.ps1` mô phỏng cách Antigravity khớp luật theo tài liệu, không chạy chính `agy`.

## Ghi công

- [Ponytail](https://github.com/DietrichGebert/ponytail) của Dietrich Gebert (MIT), ghim tại commit `c018488`. [Giấy phép](skills/ponytail/LICENSE).
- [mattpocock/skills](https://github.com/mattpocock/skills): tương thích qua `-LinkSkillsForIde`, không phân phối lại.
