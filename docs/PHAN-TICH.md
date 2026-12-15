# Phân tích: Antigravity đọc gì, tốn token ở đâu

Khảo sát: 2026-12 trên Windows 11, Antigravity CLI `agy` 1.5.x + IDE. Tài liệu Antigravity thay đổi nhanh; kiểm tra lại link nguồn khi cập nhật.

## 1. Antigravity nạp cấu hình từ đâu

| Thành phần | Toàn cục | Theo dự án | Ghi chú |
|---|---|---|---|
| Rules | `~/.gemini/AGENTS.md`, `~/.gemini/GEMINI.md`, `~/.gemini/config/rules/*.md` (cần frontmatter `trigger`) | `AGENTS.md`/`GEMINI.md`, `.agents/rules/*.md` | Cộng dồn; ngân sách riêng 20.000 token; 24 KB/file |
| Skills | `~/.gemini/config/skills/` (IDE + App + CLI), `~/.agents/skills/` (**chỉ App + CLI, không IDE**) | `.agents/skills/` | Quét 1 cấp; trùng tên thì `config/skills` thắng |
| Workflows | `~/.gemini/config/global_workflows/` | `.agents/workflows/` | **Đã deprecated**, dùng skill thay thế (skill tự thành `/lệnh`) |
| MCP | `~/.gemini/config/mcp_config.json` | `.agents/mcp_config.json` | |
| Hooks | `~/.gemini/config/hooks.json` | `.agents/hooks.json` | **Dùng chung IDE + App + CLI**; hook trong `settings.json` của CLI bị bỏ qua |
| Plugins | `~/.gemini/config/plugins/<tên>/` | `.agents/plugins/<tên>/` | Có thể mang skills, rules, MCP, hooks |
| Settings | CLI: `~/.gemini/antigravity-cli/settings.json` | — | IDE/App: chỉ có giao diện, không có file JSON |

Nguồn: [Skills](https://antigravity.google/docs/skills), [Rules](https://antigravity.google/docs/rules), [MCP](https://antigravity.google/docs/mcp), [Hooks](https://antigravity.google/docs/hooks), [Settings](https://antigravity.google/docs/settings), [CLI plugins](https://antigravity.google/docs/cli/plugins), [Workflows → Skills](https://antigravity.google/docs/migration/workflows-to-skills).

## 2. Cái bẫy hay gặp

- Cài skill bằng `npx skills add ...` (ví dụ bộ Matt Pocock) ghi vào `~/.agents/skills`: CLI thấy, **IDE không thấy**. `install.ps1 -LinkSkillsForIde` tạo junction trong `~/.gemini/config/skills` để IDE cũng thấy.
- Công cụ khác (orchestrator, plugin) có thể đã thêm hook vào `~/.gemini/config/hooks.json`. Installer chỉ thêm khoá `agsetup-guard` và giữ nguyên các hook khác.
- Mặc định: `toolPermission` = `request-review`, sandbox tắt, chưa có `permissions`.

## 3. Đo chi phí (scripts/measure.ps1)

| Hạng mục | Trước | Sau khi cài (ước tính) | Ngân sách |
|---|---|---|---|
| Mô tả skill | ~1.620 token (28 skill Matt Pocock) | ~2.000 (+4 skill) | 20.000 chung với MCP |
| Rules always-on | 0 | ~1.100 (`core` ~420 + `ponytail` ~700) | 20.000 riêng |
| MCP | 0 | 0 | |

**Kết luận quan trọng:** skill **không** phải chỗ tốn token (8% ngân sách). Cắt bớt skill gần như không tiết kiệm. Chỗ tốn thật:
1. **Hội thoại dài**: mỗi lượt gửi lại toàn bộ lịch sử. Đây là nguồn tốn lớn nhất.
2. **Vòng thử-sai**: agent sửa sai, chạy lại, đọc lại file.
3. **Code và câu trả lời dài dòng**: Ponytail nhắm vào đây (benchmark *của tác giả*: −45% output token, −26% chi phí; chưa kiểm chứng độc lập).
4. **MCP**: khi bạn bắt đầu thêm server.

Vì vậy bộ cài tập trung vào: rule chống thử-sai và dài dòng (`core.md`), Ponytail, thói quen làm việc (`THOI-QUEN-TOKEN.md`), và kỷ luật MCP. Không ép bạn bỏ skill.

## 4. Những điều chưa xác nhận được
- Tên key frontmatter cho rule kiểu `glob` (xem `templates/project/.agents/rules/example-glob-rule.md`).
- Hook chạy qua shell nào trên Windows: đã dùng wrapper `.cmd` gọi `node` (đã chạy được trên Windows 11).
- Khi nhiều hook PreToolUse trả quyết định khác nhau (hook của công cụ khác + guard), docs không nói cách gộp; guard chỉ trả `deny`/`force_ask` hoặc `{}`.
- Sandbox terminal Windows (AppContainer) có làm hỏng lệnh dev (npm, mạng) không: cần thử bằng `agy --sandbox`.
