---
trigger: glob
globs: "**/*.test.ts,**/*.spec.ts"
---

<!-- Chỉ nạp khi agent làm việc với file khớp glob, nên không tốn token ở các việc khác.
     Các trigger khác: always_on, model_decision (thêm description:), manual (gọi bằng @tên).
     LƯU Ý: tên key "globs" chưa được xác nhận trong docs; nếu rule không nạp, tạo rule
     qua giao diện Customizations > Rules rồi xem frontmatter Antigravity sinh ra. -->

# Tests
- Use the project's existing test helpers and factories; do not add new test libraries.
- One behaviour per test; name tests after the behaviour, not the function.
