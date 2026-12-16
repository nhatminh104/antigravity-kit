# Antigravity đọc cấu hình từ đâu

Khảo sát tháng 12/2026 từ tài liệu chính thức, với `agy` 1.5.31 trên Windows 11. Antigravity thay đổi nhanh, hãy xem lại link nguồn khi cập nhật.

| Thành phần | Toàn cục | Theo dự án | Ghi chú |
|---|---|---|---|
| Rules | `~/.gemini/AGENTS.md`, `~/.gemini/GEMINI.md`, `~/.gemini/config/rules/*.md` | `AGENTS.md`, `GEMINI.md`, `.agents/rules/*.md` | Tối đa 20.000 token tổng, 24 KB mỗi file. Tài liệu không liệt kê `CLAUDE.md` |
| Skills | `~/.gemini/config/skills/`; `~/.agents/skills/` (App và CLI, **không có IDE**) | `.agents/skills/` | Trùng tên thì `config/skills` thắng |
| MCP | `~/.gemini/config/mcp_config.json` | `.agents/mcp_config.json` | Mặc định chỉ nạp tên công cụ, đọc mô tả khi cần |
| Hooks | `~/.gemini/config/hooks.json` | `.agents/hooks.json` | Hook lỗi hoặc quá giờ thì lệnh vẫn chạy |
| Cài đặt | CLI: `~/.gemini/antigravity-cli/settings.json` | | IDE/App chỉ chỉnh trong giao diện |

## Những điểm dễ nhầm

- **Từ 1.5.7, `agy` khởi động ở chế độ `auto` nếu máy hỗ trợ**, tức là tự sửa file và tự chạy lệnh nó coi là an toàn. `toolPermission: request-review` chỉ áp dụng ngoài `auto`. Bộ kit đặt `"agentMode": ""` để quay về chế độ hỏi. ([Modes](https://antigravity.google/docs/cli/modes))
- **`agy` tự xoá khoá có giá trị mặc định** khi ghi lại `settings.json`. Thấy thiếu `toolPermission` sau khi cài là bình thường. ([Settings](https://antigravity.google/docs/settings))
- **Luật lệnh trên Windows phải khớp cả dòng.** `command(sudo)` không chặn được `sudo npm i`, nên bộ kit dùng `regex:`. Thứ tự ưu tiên: deny, ask, allow. ([Permissions](https://antigravity.google/docs/permissions))
- **Rule thiếu hoặc sai `trigger` bị bỏ qua mà không báo.** Giá trị hợp lệ: `always_on`, `glob` (kèm `globs`), `model_decision` (kèm `description`), `manual`. ([Rules](https://antigravity.google/docs/rules))

## Chưa xác nhận được

- `agy` có giữ `"agentMode": ""` sau khi tự ghi lại file hay không. Hãy nhìn góc dưới bên phải của CLI.
- Đường dẫn trong luật `write_file(...)` có phân biệt chữ hoa, chữ thường hay không.
- `CLAUDE.md` có thật sự bị bỏ qua hay không.
- Hook có chạy trong IDE trên Windows hay không: tài liệu nói có, diễn đàn có người báo không.
