# Thói quen tiết kiệm token

Cấu hình chỉ giải quyết phần nhỏ. Phần lớn token bị tiêu do **cách làm việc**, vì mỗi lượt gửi lại toàn bộ lịch sử hội thoại.

## Mỗi phiên
1. **Một hội thoại, một việc.** Đổi chủ đề thì mở hội thoại mới. Với CLI: thoát rồi chạy `agy` lại; chỉ dùng `agy -c` khi đúng là tiếp tục việc cũ.
2. **Việc dài thì bàn giao.** Gần xong một chặng, gọi `/handoff` (skill Matt Pocock) để agent viết tóm tắt, rồi mở hội thoại mới bắt đầu từ tóm tắt đó.
3. **Dọn hội thoại cũ:** `agy conversations` (list / clean / compact).
4. **Lên kế hoạch trước việc lớn:** `agy --mode plan` hoặc `/grilling`, `/to-spec`. Sai hướng từ đầu là kiểu tốn nhất.

## Cách giao việc
- **Chỉ đúng chỗ:** "sửa hàm `calcTax` trong `src/billing/tax.ts`" rẻ hơn nhiều so với "sửa lỗi thuế".
- **Dán đoạn lỗi, không dán cả log.** Chỉ phần stack trace liên quan.
- **Nêu tiêu chí xong:** "xong khi `pnpm test tax` pass". Agent không phải đoán, ít vòng lặp.
- **Gom yêu cầu nhỏ** thành một tin nhắn thay vì năm tin nhắn.

## Chọn mô hình và mức suy luận
- Việc nhỏ (đổi tên, sửa typo, câu hỏi nhanh): mô hình nhanh/rẻ hơn, hoặc `agy --effort low`.
- Thiết kế, debug khó, refactor lớn: mô hình mạnh, effort cao. Rẻ hơn so với để mô hình yếu thử-sai nhiều vòng.
- `agy usage` để xem hạn mức đã dùng.

## Ponytail
- Mặc định rule ở mức **full**. Muốn agent phản biện yêu cầu trước khi làm, nói "ponytail ultra"; muốn dừng, nói "normal mode".
- `/ponytail-review` trước khi commit; `/ponytail-audit` khi nhận repo mới; `/ponytail-debt` để xem các chỗ làm tắt.

## Theo dõi
- `.\scripts\measure.ps1 -Workspace <dự án>` sau mỗi lần thêm skill/MCP/rule.
- Nếu rule always-on của một dự án vượt ~1.500 token, chuyển bớt sang rule `glob` hoặc `model_decision`.
