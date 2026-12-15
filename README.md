# antigravity-kit

**Bộ cấu hình bảo mật và tiết kiệm token cho Google Antigravity (IDE, App và CLI `agy`).**

*A security-first, token-lean configuration kit for Google Antigravity on Windows: a PreToolUse guard hook, always-on rules, curated skills and hardened CLI permissions. Documentation is in Vietnamese.*

![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D6)
![Node](https://img.shields.io/badge/node-%3E%3D18-339933)
![Tests](https://img.shields.io/badge/tests-167%20cases-brightgreen)

---

## Mục lục

- [Tổng quan](#tổng-quan)
- [Tính năng](#tính-năng)
- [Yêu cầu](#yêu-cầu)
- [Cài đặt](#cài-đặt)
- [Tuỳ chọn cài đặt](#tuỳ-chọn-cài-đặt)
- [Gỡ cài đặt](#gỡ-cài-đặt)
- [Mô hình bảo mật](#mô-hình-bảo-mật)
- [Cấu trúc thư mục](#cấu-trúc-thư-mục)
- [Thêm skill, plugin hoặc MCP mới](#thêm-skill-plugin-hoặc-mcp-mới)
- [Giới hạn đã biết](#giới-hạn-đã-biết)
- [Tài liệu](#tài-liệu)
- [Ghi công](#ghi-công)

## Tổng quan

Antigravity cho phép agent đọc, ghi file và chạy lệnh terminal trên máy của bạn. Cấu hình mặc định ưu tiên sự tiện lợi: nhiều nghiên cứu bảo mật đã chỉ ra agent có thể bị prompt injection điều khiển để đọc secrets, gửi dữ liệu ra ngoài hoặc cài cấu hình độc hại vào thư mục toàn cục.

`antigravity-kit` bổ sung nhiều lớp phòng thủ, đồng thời giảm lượng token tiêu tốn vào những vòng thử-sai và câu trả lời dài dòng. Mọi thay đổi đều **xem trước được**, **tự sao lưu** và **gỡ được hoàn toàn**.

## Tính năng

| Thành phần | Mô tả |
|---|---|
| **Guard hook** | Hook `PreToolUse` viết bằng Node, không dependency, áp dụng cho cả IDE, App và CLI. Chặn tải mã rồi thực thi, PowerShell mã hoá, gửi dữ liệu tới endpoint exfiltration, `git push --force`, xoá ổ đĩa, đọc khoá SSH/credential, tắt Defender. Yêu cầu xác nhận khi đọc `.env`, sửa cấu hình agent hoặc git, cài plugin/MCP, xoá đệ quy. Tự bảo vệ trước việc bị sửa hoặc gỡ. |
| **Quyền CLI** | `request-review` mặc định, danh sách `deny` cho thư mục nhạy cảm và cấu hình agent, `allow` chỉ dành cho một số lệnh chỉ-đọc với flag nằm trong danh sách trắng. |
| **Rules luôn bật** | `core` (giao tiếp ngắn gọn, hạn chế thử-sai, nguyên tắc an toàn) và `ponytail` (viết lượng code tối thiểu đủ để giải quyết vấn đề). Tổng khoảng 1.100 token. |
| **Skills** | `ponytail-review`, `ponytail-audit`, `ponytail-debt` và `vet-extension` (quy trình kiểm tra một extension trước khi cài). |
| **Công cụ** | `install`, `uninstall`, `backup`, `audit` (quét mã độc tĩnh), `measure` (ước tính chi phí token cố định). |
| **Mẫu dự án** | `AGENTS.md`, rule theo glob, `mcp_config.json` theo dự án. |

## Yêu cầu

- Windows 10 hoặc 11
- Google Antigravity IDE/App và/hoặc Antigravity CLI (`agy`)
- Node.js 18 trở lên, có trong `PATH`
- PowerShell 5.1 trở lên (có sẵn trên Windows)

## Cài đặt

```powershell
git clone https://github.com/nhatminh104/antigravity-kit.git
cd antigravity-kit

# 1. Chạy bộ kiểm thử
powershell -ExecutionPolicy Bypass -File .\hooks\test-guard.ps1
powershell -ExecutionPolicy Bypass -File .\settings\test-allowlist.ps1

# 2. Xem trước các thay đổi (không ghi gì)
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1

# 3. Cài đặt (tự động sao lưu trước khi ghi)
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -Apply
```

Sau khi cài, khởi động lại Antigravity IDE/App và mọi phiên `agy` đang chạy. Tiếp theo, thực hiện [checklist cấu hình giao diện IDE/App](docs/BAO-MAT.md#checklist-cho-ide--app-cài-trong-giao-diện-không-có-file-json), vì IDE không lưu cài đặt bảo mật trong file.

Trình cài đặt **không ghi đè** cấu hình hiện có: các khoá như `model`, `trustedWorkspaces` và hook của công cụ khác được giữ nguyên.

## Tuỳ chọn cài đặt

| Tham số | Tác dụng |
|---|---|
| `-Apply` | Thực hiện cài đặt. Không có tham số này, script chỉ in kế hoạch. |
| `-LinkSkillsForIde` | IDE không đọc `~/.agents/skills` (nơi `npx skills add` cài skill). Tham số này tạo junction trong `~/.gemini/config/skills` để IDE cũng nhận các skill đó. |
| `-GuardReads` | Guard kiểm tra cả thao tác đọc file (bảo vệ khoá SSH trong IDE). Thêm khoảng 0,3 giây cho mỗi lần đọc. |
| `-EnableSandbox` | Bật sandbox terminal cho CLI. Nên thử trước một phiên với `agy --sandbox`. |
| `-NoPonytail` | Không cài rule và skill Ponytail. |

## Gỡ cài đặt

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1          # xem trước
powershell -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1 -Apply   # gỡ
```

Script chỉ gỡ đúng những gì đã được ghi trong manifest `~/.gemini/agsetup/installed.json` và khôi phục các khoá cài đặt về giá trị trước khi cài. Bản sao lưu đầy đủ của mỗi lần cài/gỡ nằm trong `~/.gemini/agsetup-backups/`.

## Mô hình bảo mật

Các lớp phòng thủ, theo thứ tự ưu tiên:

1. **Người dùng duyệt lệnh** (`toolPermission: request-review`): lớp chính.
2. **Quyền CLI** (`permissions.deny/ask/allow`): do Antigravity CLI thực thi.
3. **Guard hook**: áp dụng cho mọi bề mặt, kể cả IDE vốn không có file cấu hình quyền.
4. **Rules**: hướng dẫn agent coi nội dung bên ngoài là dữ liệu, không phải chỉ thị.
5. **Quy trình kiểm tra extension**: quarantine, quét tĩnh, đọc thủ công, ghim commit.

Chi tiết về các mối đe doạ đã được công bố và cách bộ này xử lý từng mối: [docs/BAO-MAT.md](docs/BAO-MAT.md).

## Cấu trúc thư mục

```
antigravity-kit/
├── hooks/              Guard hook (guard.js, guard.cmd) và bộ kiểm thử
├── settings/           Quyền CLI và bộ kiểm thử allowlist
├── rules/global/       Rules luôn bật
├── skills/
│   ├── custom/         Skill viết riêng cho bộ này
│   └── ponytail/       Skill vendored từ Ponytail (MIT)
├── scripts/            install, uninstall, backup, audit, measure
├── mcp/                Hướng dẫn và mẫu cấu hình MCP
├── templates/project/  Mẫu cấu hình cho một dự án mới
├── vetted/SOURCES.md   Nguồn bên thứ ba đã kiểm tra, kèm commit được ghim
└── docs/               Phân tích, bảo mật, thói quen tiết kiệm token
```

## Thêm skill, plugin hoặc MCP mới

1. Gọi `/vet-extension <url>` trong Antigravity, hoặc clone vào một thư mục tạm và chạy `.\scripts\audit.ps1 -Path <thư-mục>`.
2. Đọc thủ công mọi file mà Antigravity sẽ nạp. Kết quả quét sạch không đồng nghĩa với an toàn.
3. Ghi kết luận và commit được ghim vào `vetted/SOURCES.md`.
4. Đặt MCP theo từng dự án (`.agents/mcp_config.json`) và giới hạn bằng `enabledTools`. Xem [mcp/README.md](mcp/README.md).
5. Chạy `.\scripts\measure.ps1` để kiểm tra chi phí token thay đổi.

## Giới hạn đã biết

- Hook của người dùng hoạt động theo cơ chế *fail-open*: nếu Node bị gỡ, hook lỗi hoặc vượt thời gian chờ, lệnh vẫn được thực thi.
- Guard dựa trên so khớp mẫu, nên có thể bị vượt qua bằng cách viết lệnh khác đi (ghép chuỗi, biến môi trường, script trung gian).
- Agent chạy dưới tài khoản Windows của người dùng, vì vậy thuộc tính chỉ-đọc không phải rào chắn tuyệt đối. Bộ kit không dùng ACL hay quyền admin và không chạm vào file hệ thống.
- `uninstall.ps1` chỉ gỡ những quy tắc và giá trị do bộ kit đặt; quy tắc quyền bạn tự thêm sau khi cài, hoặc giá trị bạn tự đổi, được giữ nguyên.
- Một số chi tiết chưa được tài liệu chính thức xác nhận; xem [docs/PHAN-TICH.md](docs/PHAN-TICH.md#4-những-điều-chưa-xác-nhận-được).

Guard là lưới an toàn, không thay thế việc đọc kỹ lệnh trước khi duyệt.

## Tài liệu

- [Phân tích: Antigravity đọc cấu hình từ đâu và tốn token ở đâu](docs/PHAN-TICH.md)
- [Bảo mật: mối đe doạ, phòng thủ, checklist IDE/App](docs/BAO-MAT.md)
- [Thói quen làm việc tiết kiệm token](docs/THOI-QUEN-TOKEN.md)
- [Cấu hình MCP](mcp/README.md)

## Ghi công

- [Ponytail](https://github.com/DietrichGebert/ponytail) của Dietrich Gebert (MIT): rule và skill review/audit/debt được vendor tại commit `c018488`. Giấy phép: [skills/ponytail/LICENSE](skills/ponytail/LICENSE).
- [mattpocock/skills](https://github.com/mattpocock/skills): tương thích và được hỗ trợ qua tuỳ chọn `-LinkSkillsForIde`; không phân phối lại trong repo này.
- Tài liệu chính thức của [Google Antigravity](https://antigravity.google/docs).
