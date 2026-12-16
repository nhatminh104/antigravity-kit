# Thói quen giúp AI làm đúng và đỡ tốn hạn mức

Mỗi lượt đều gửi lại lịch sử hội thoại, nên chat dài và sửa đi sửa lại là hai chỗ tốn nhất.

## Giao việc
- **Chỉ đúng chỗ:** "sửa hàm `calcTax` trong `src/billing/tax.ts`", thay vì "sửa lỗi thuế".
- **Nói rõ khi nào là xong:** "xong khi `pnpm test tax` đạt".
- **Dán đoạn lỗi liên quan**, không dán cả log.
- **Gom các yêu cầu nhỏ** vào một tin nhắn.
- **Việc lớn hoặc còn mơ hồ:** dùng `/plan` trước.

## Trong lúc làm
- **Một hội thoại, một việc.** Đổi chủ đề thì mở hội thoại mới.
- **Cùng một việc nhưng chat đã dài:** `/compact <điều cần giữ>`.
- **Chuyển sang hội thoại hoặc công cụ khác:** `/handoff` (skill Matt Pocock).
- **Hỏi ngoài lề:** `/btw`, không làm dài lịch sử chính.
- **AI đi sai hướng:** Esc rồi `/rewind` (CLI) hoặc **Revert** (App), thay vì giải thích thêm.
- **Xem token đi đâu:** `/context` (CLI).

## Chọn mô hình
- Việc nhỏ, rõ ràng: mô hình nhanh hoặc `/effort low`.
- Thiết kế, lỗi khó, sửa nhiều file: mô hình mạnh.

## Thêm rule hay skill
1. Chỉ thêm khi AI đã sai ở điểm đó, hoặc khi điều đó không thể suy ra từ code.
2. Ưu tiên lệnh chính xác và điều cấm ngắn. Tránh lời khuyên chung.
3. Thử lại cùng một việc, có và không có dòng đó. Không thấy khác thì bỏ.

Trong một nghiên cứu, [92/98 skill không có tác dụng đáng kể](https://arxiv.org/abs/2603.15401). Nghiên cứu này không đo trên Antigravity.

Nguồn: [Context and tokens](https://antigravity.google/docs/learn/context-and-tokens), [Compact](https://antigravity.google/docs/commands/compact), [Context](https://antigravity.google/docs/cli/commands/context).
