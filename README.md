# antigravity-kit

Bộ cấu hình gọn nhẹ cho Google Antigravity (IDE, App và CLI `agy`) trên Windows. Bộ kit giúp agent bám sát yêu cầu, kiểm chứng kết quả trước khi báo hoàn thành và tuân thủ các giới hạn an toàn rõ ràng.

*A lightweight Google Antigravity configuration for Windows: concise working rules, a single safety policy, CLI permissions and code review skills.*

**Mục lục:** [Thành phần](#thành-phần) · [Yêu cầu](#yêu-cầu) · [Cài đặt](#cài-đặt) · [Nâng cấp và gỡ cài đặt](#nâng-cấp-và-gỡ-cài-đặt) · [Hướng dẫn sử dụng](#hướng-dẫn-sử-dụng) · [Mô hình an toàn](#mô-hình-an-toàn) · [Kiểm thử](#kiểm-thử) · [Tài liệu](#tài-liệu) · [Ghi công](#ghi-công)

## Thành phần

| Thành phần | Chức năng | Phạm vi |
|---|---|---|
| `rules/global/core.md` | Nguyên tắc làm việc: làm rõ yêu cầu, không phỏng đoán API, kiểm chứng trước khi báo hoàn thành | IDE, App, CLI |
| `rules/global/ponytail.md` | Nguyên tắc viết mã: dùng lượng mã tối thiểu đáp ứng đầy đủ yêu cầu | IDE, App, CLI |
| `rules/global/safety.md` | Chính sách an toàn, tập trung trong một tệp duy nhất | IDE, App, CLI |
| `settings/` | Yêu cầu phê duyệt trước khi chạy lệnh; từ chối các nhóm lệnh nguy hiểm | CLI |
| `skills/` | `ponytail-review`, `ponytail-audit`, `ponytail-debt`, `vet-extension` | IDE, App, CLI |
| `templates/project/` | Mẫu `AGENTS.md` cho từng dự án | Sao chép thủ công |

Bộ kit không cài đặt hook, plugin hay máy chủ MCP.

## Yêu cầu

- Windows 10 hoặc 11
- PowerShell 5.1 trở lên (có sẵn trên Windows)
- Google Antigravity IDE, App hoặc CLI `agy`

## Cài đặt

Chạy các lệnh sau trong cửa sổ PowerShell thông thường. Trình cài đặt từ chối chạy với quyền quản trị viên.

```powershell
git clone https://github.com/nhatminh104/antigravity-kit.git
cd antigravity-kit

# 1. Xem trước các thay đổi (không ghi dữ liệu)
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1

# 2. Cài đặt (tự động sao lưu trước khi ghi)
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -Apply
```

| Tham số | Tác dụng |
|---|---|
| `-Apply` | Áp dụng thay đổi. Nếu không có tham số này, trình cài đặt chỉ hiển thị kế hoạch. |
| `-LinkSkillsForIde` | Liên kết các skill trong `~/.agents/skills` (nơi `npx skills add` cài đặt) để IDE có thể sử dụng. |

### Thiết lập sau khi cài đặt

1. Khởi động lại Antigravity và mọi phiên `agy` đang chạy.
2. Trong IDE hoặc App, đặt **Terminal command auto execution** thành **Request Review**. Thiết lập này chỉ có trong giao diện nên cần thực hiện thủ công.
3. Mở `agy` và kiểm tra góc dưới bên phải. Nếu hiển thị `auto`, nhấn Shift+Tab để chuyển sang chế độ khác, vì chế độ này tự động phê duyệt một số lệnh.

## Nâng cấp và gỡ cài đặt

**Nâng cấp:** cập nhật mã nguồn rồi chạy lại lệnh cài đặt. Các thành phần không còn thuộc phiên bản mới sẽ được gỡ bỏ. Những khoá an toàn `agentMode`, `toolPermission` và `allowNonWorkspaceAccess` được đặt lại theo cấu hình của bộ kit.

**Gỡ cài đặt:**

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1          # xem trước
powershell -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1 -Apply   # gỡ cài đặt
```

Trình gỡ cài đặt chỉ loại bỏ các thành phần do bộ kit tạo ra và giữ nguyên những thiết lập do người dùng bổ sung hoặc thay đổi. Các bản sao lưu được lưu tại `~/.gemini/agsetup-backups`.

## Hướng dẫn sử dụng

Các rule được áp dụng tự động. Những lệnh dưới đây được gọi khi cần.

| Tình huống | Thao tác |
|---|---|
| Thiết lập dự án mới | Sao chép `templates/project/AGENTS.md` vào thư mục gốc và điền các lệnh thực tế |
| Dự án đã có `CLAUDE.md` | Tạo `AGENTS.md` tại thư mục gốc với nội dung `@[Project rules](./CLAUDE.md)` |
| Yêu cầu lớn hoặc chưa rõ ràng | `/plan` |
| Rà soát thay đổi trước khi commit | `/ponytail-review` |
| Đánh giá tổng thể một kho mã nguồn | `/ponytail-audit` |
| Kiểm tra thay đổi giao diện | `/browser` |
| Thu gọn hội thoại dài | `/compact <nội dung cần giữ>` |
| Quay lại khi agent đi sai hướng | Nhấn Esc, sau đó dùng `/rewind` |
| Đánh giá skill, plugin hoặc MCP của bên thứ ba | `/vet-extension <url>` trước khi cài đặt |

## Mô hình an toàn

**Trình cài đặt** chỉ ghi dữ liệu trong `~/.gemini`. Quá trình dừng lại trước khi thay đổi bất kỳ tệp nào nếu phát hiện quyền quản trị viên, đường dẫn nằm ngoài `~/.gemini` hoặc tệp cấu hình không hợp lệ.

**Agent** được giới hạn bởi ba lớp, xếp theo mức độ tin cậy giảm dần:

1. **Phân quyền của Windows.** Khi Antigravity chạy không có quyền quản trị viên, Windows ngăn việc sửa đổi hầu hết tệp hệ thống. Nên mở Antigravity từ thư mục dự án, không mở từ `C:\Windows\System32`.
2. **Phê duyệt của người dùng.** Cần đọc kỹ từng lệnh trước khi phê duyệt và không bật `Always Proceed` hoặc `Turbo`.
3. **Rule và danh sách `deny`.** Danh sách này từ chối các dạng phổ biến của những thao tác như quản lý phân vùng, sửa registry, xoá ổ đĩa, ghi vào thư mục hệ thống, force push và thực thi mã tải trực tiếp từ Internet.

> [!IMPORTANT]
> Rule là chỉ dẫn, không phải cơ chế cưỡng chế. Danh sách `deny` chỉ áp dụng cho CLI và có thể không nhận diện được các biến thể lệnh khác. Hai cơ chế này không thay thế việc phê duyệt của người dùng.

## Kiểm thử

```powershell
powershell -ExecutionPolicy Bypass -File .\tests\test-permissions.ps1
powershell -ExecutionPolicy Bypass -File .\tests\test-install.ps1
```

- `test-permissions.ps1` mô phỏng cơ chế đối chiếu quyền theo tài liệu của Antigravity và không chạy trực tiếp `agy`.
- `test-install.ps1` kiểm tra quy trình cài đặt, nâng cấp và gỡ cài đặt trong thư mục tạm, không tác động đến cấu hình hiện có.

## Tài liệu

- [Cấu hình Antigravity: vị trí và lưu ý](docs/PHAN-TICH.md)
- [Thực hành sử dụng hiệu quả và tiết kiệm token](docs/THOI-QUEN-TOKEN.md)
- [Hướng dẫn bổ sung MCP](mcp/README.md)
- [Nguồn bên thứ ba đã kiểm duyệt](vetted/SOURCES.md)

## Ghi công

- [Ponytail](https://github.com/DietrichGebert/ponytail) của Dietrich Gebert, phát hành theo [giấy phép MIT](skills/ponytail/LICENSE), cố định tại commit `c018488`.
- [mattpocock/skills](https://github.com/mattpocock/skills): tương thích thông qua `-LinkSkillsForIde`, không được phân phối lại trong kho mã nguồn này.
