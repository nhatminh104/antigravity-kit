# MCP: ít server, đúng dự án, quyền tối thiểu

Không có MCP nào (`agy mcp list` → trống) là trạng thái tốt nhất cho token. Chỉ thêm khi có nhu cầu cụ thể.

## Vì sao MCP là chỗ tốn nhất
- Định nghĩa tool của mọi server đang bật được nạp vào context và **dùng chung ngân sách 20.000 token** với skills (ví dụ: mô tả của 28 skill Matt Pocock chỉ tốn ~1.600).
- Một server lớn có thể mang vài chục tool. Thêm 2–3 server là có thể chiếm phần lớn ngân sách.

## Quy tắc
1. **Theo dự án, không toàn cục.** Đặt ở `<dự án>/.agents/mcp_config.json`, không đặt ở `~/.gemini/config/mcp_config.json`, trừ server bạn dùng ở *mọi* dự án.
2. **Giới hạn tool bằng `enabledTools`** (allowlist). Ưu tiên chỉ bật tool đọc.
3. **Tắt thay vì xoá**: `"disabled": true` giữ cấu hình nhưng không nạp.
4. **Không ghi key vào file.** Dùng biến môi trường của hệ thống; không commit file chứa token.
5. **Audit trước khi thêm**: chạy skill `/vet-extension` hoặc `scripts/audit.ps1` trên mã nguồn server; ghim phiên bản (`pkg@1.2.3`, không dùng `@latest`).
6. **Quyền**: MCP tool chưa cấu hình mặc định ở chế độ hỏi. Giữ nguyên. Chỉ `allow` từng tool đọc cụ thể khi đã tin: `mcp(server/tool)`, không bao giờ `mcp(*)`.

## Định dạng (xem `_template.json`)
- `command` + `args` (stdio) hoặc `serverUrl` (HTTP). Không hỗ trợ `httpUrl`/`sseUrl`.
- Tuỳ chọn: `env`, `cwd`, `headers`, `disabled`, `enabledTools`, `disabledTools`, `timeoutSeconds`.

## Lệnh hữu ích
```powershell
agy mcp list            # xem server đang có
agy mcp disable <tên>   # tắt tạm
.\scripts\measure.ps1 -Workspace D:\Project\<dự án>   # xem chi phí
```

Nguồn: https://antigravity.google/docs/mcp
