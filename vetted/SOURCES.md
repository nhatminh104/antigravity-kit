# Nguồn bên thứ ba đã audit

Chỉ thêm dòng sau khi đã đọc toàn bộ file mà Antigravity sẽ nạp. Khi cập nhật: xem `git diff <cũ>..<mới>` rồi audit lại phần thay đổi.

| Nguồn | Commit ghim | Ngày audit | Lấy gì | Không lấy gì / lý do | Kết luận |
|---|---|---|---|---|---|
| [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail) (MIT) | `c01848810e995f356b91dfcf5d1d24fa8c5dda67` | 2026-12-15 | `.agents/rules/ponytail.md` → `rules/global/ponytail.md`; skills `ponytail-review`, `ponytail-audit`, `ponytail-debt` (nguyên văn) | `ponytail-task-to-pr`: tự push và đăng bình luận lên GitHub; dùng khoá `disable-model-invocation` của Claude Code mà Antigravity không có, nên agent có thể tự kích hoạt. `ponytail-gain`, `ponytail-help`: chỉ quảng bá, nhắc lệnh của Claude Code. Skill `ponytail`: trùng với rule always-on. Toàn bộ hook JS, band, benchmark: Antigravity không chạy hook của Ponytail. | **Đạt.** Chỉ Markdown, không URL lạ, không lệnh mạng, không Unicode ẩn. Cờ "silently"/"token" của scanner là báo động giả (ngữ cảnh: "comment bị bỏ quên", "output tokens"). |
| [mattpocock/skills](https://github.com/mattpocock/skills) (đã cài sẵn ở `~/.agents/skills`) | `fe3b143d813e0d9f0b22531e4e4c5f239745d643` | 2026-12-15 | 28 skill như đã cài | — | **Đạt.** Quét 28 skill: không Unicode ẩn. 3 cờ đã đọc tay: `wizard/template.sh` và `diagnosing-bugs/scripts/hitl-loop.template.sh` là mẫu tương tác chỉ chạy khi người dùng chủ động; "without asking" trong `setup-matt-pocock-skills` chỉ là tạo `GLOSSARY.md` mặc định. |
