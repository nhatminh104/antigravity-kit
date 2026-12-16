# Thêm MCP

Bộ kit không cài MCP nào. Chỉ thêm khi một dự án thật sự cần: `git`, `gh` và `/browser` đã lo phần lớn việc hằng ngày.

MCP mặc định chỉ nạp tên công cụ, nên lý do chính để dè dặt là **quyền truy cập và độ tin cậy**, không phải token.

1. **Kiểm tra trước** bằng `/vet-extension <url>`, và ghim phiên bản (`pkg@1.2.3`, không dùng `@latest`).
2. **Đặt theo dự án** ở `<dự án>/.agents/mcp_config.json`. Mẫu: [`_template.json`](_template.json).
3. **Giới hạn bằng `enabledTools`**, ưu tiên công cụ chỉ đọc.
4. **Không ghi khoá hay mật khẩu vào file.** Dùng biến môi trường.
5. **Giữ chế độ hỏi.** Chỉ cho phép từng công cụ đọc cụ thể, không bao giờ `mcp(*)`.
6. Không dùng nữa thì đặt `"disabled": true`.

Nguồn: [MCP](https://antigravity.google/docs/mcp)
