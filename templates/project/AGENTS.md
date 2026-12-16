# <Tên dự án>

<!-- Giữ ngắn: chỉ ghi điều AI KHÔNG tự suy ra được từ code. Đừng mô tả cây thư mục.
     Đã có CLAUDE.md? Thay toàn bộ file này bằng một dòng: @[Project rules](./CLAUDE.md) -->

## Commands
- Install: `<pnpm install>`
- Dev: `<pnpm dev>`
- One test: `<pnpm test path/to/file>`
- Typecheck, lint: `<pnpm typecheck && pnpm lint>`

## Conventions
- <ví dụ: gọi DB ở src/services, không gọi từ component>
- <ví dụ: mọi API route kiểm tra input bằng zod>

## Do not touch
- <ví dụ: migrations/ đã chạy trên production, generated/>

## Done when
- Typecheck, lint and the narrowest relevant test pass.
- UI change: checked with /browser on desktop and at 390px, no console errors.
