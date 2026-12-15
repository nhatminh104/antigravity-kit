# antigravity-setup

Bộ cấu hình cho Google Antigravity (IDE + App + CLI `agy`): **an toàn trước, gọn token, làm việc hiệu quả**. Mọi thứ cài được, xem trước được, và gỡ được.

## Có gì

| Thư mục | Nội dung | Cài vào |
|---|---|---|
| `rules/global/` | `core.md` (giao tiếp gọn, chống thử-sai, an toàn) + `ponytail.md` (lazy senior dev, vendored) | `~/.gemini/config/rules/agsetup-*.md` |
| `skills/ponytail/` | `ponytail-review`, `ponytail-audit`, `ponytail-debt` (đã audit, ghim commit) | `~/.gemini/config/skills/` |
| `skills/custom/` | `vet-extension`: quy trình audit skill/plugin/MCP trước khi cài | `~/.gemini/config/skills/` |
| `hooks/` | `guard.js` (Node, không dependency) chặn lệnh nguy hiểm, 48 test | `~/.gemini/agsetup/` + `~/.gemini/config/hooks.json` |
| `settings/` | Quyền và deny-list cho CLI, kèm test allowlist | gộp vào `~/.gemini/antigravity-cli/settings.json` |
| `mcp/` | Hướng dẫn và template MCP theo dự án | thủ công, theo dự án |
| `templates/project/` | `AGENTS.md`, rule `glob`, `mcp_config.json` rỗng | chép vào dự án mới |
| `scripts/` | `install`, `uninstall`, `backup`, `audit`, `measure` | — |
| `docs/` | `PHAN-TICH.md`, `BAO-MAT.md`, `THOI-QUEN-TOKEN.md` | — |
| `vetted/SOURCES.md` | Nguồn bên thứ ba, commit ghim, kết luận audit | — |

Bộ Matt Pocock đã cài sẵn ở `~/.agents/skills` được **giữ nguyên**. Tuỳ chọn `-LinkSkillsForIde` tạo junction để IDE cũng thấy chúng (IDE không đọc `~/.agents/skills`).

## Cài đặt

Cần: Windows, Node.js 18+. Hook dùng Node vì khởi động nhanh hơn PowerShell khoảng 10 lần (0,35 s so với 2,5–4,8 s mỗi tool call).

```powershell
cd D:\antigravity-setup
powershell -ExecutionPolicy Bypass -File .\hooks\test-guard.ps1          # 1a. test hook (48 case)
powershell -ExecutionPolicy Bypass -File .\settings\test-allowlist.ps1   # 1b. test allowlist (40 case)
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -LinkSkillsForIde          # 2. xem trước (không ghi)
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -LinkSkillsForIde -Apply   # 3. cài (tự backup trước)
```
Sau đó khởi động lại Antigravity IDE/App và các phiên `agy`.

Tuỳ chọn: `-NoPonytail` (bỏ Ponytail), `-GuardReads` (guard kiểm cả thao tác đọc file, bảo vệ khoá SSH trong IDE; chậm thêm ~0,3 giây mỗi lần đọc), `-EnableSandbox` (bật sandbox terminal cho CLI; nên thử `agy --sandbox` một phiên trước).

Rồi làm checklist giao diện IDE/App trong [`docs/BAO-MAT.md`](docs/BAO-MAT.md#checklist-cho-ide--app-cài-trong-giao-diện-không-có-file-json).

## Gỡ / khôi phục
```powershell
.\scripts\uninstall.ps1          # xem trước
.\scripts\uninstall.ps1 -Apply   # gỡ đúng những gì đã cài, trả settings về như cũ
```
Bản sao lưu đầy đủ nằm ở `~/.gemini/agsetup-backups/<thời-gian>/`.

## Thêm skill / plugin / MCP mới
1. Trong Antigravity: `/vet-extension <url>`, hoặc tự làm: clone vào thư mục tạm rồi `.\scripts\audit.ps1 -Path <thư mục>`.
2. Đọc kết luận, ghi vào `vetted/SOURCES.md`, ghim commit.
3. MCP: đặt theo dự án ở `.agents/mcp_config.json`, dùng `enabledTools`. Xem [`mcp/README.md`](mcp/README.md).
4. `.\scripts\measure.ps1` để xem chi phí token thay đổi.

## Đọc thêm
- [Phân tích: đọc gì, tốn token ở đâu](docs/PHAN-TICH.md)
- [Bảo mật](docs/BAO-MAT.md)
- [Thói quen tiết kiệm token](docs/THOI-QUEN-TOKEN.md)
