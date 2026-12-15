# Bảo mật

## Mối đe doạ thực tế (đã được công bố)
- **Rò dữ liệu qua prompt injection**: agent đọc trang web có chỉ thị ẩn, vòng qua lệnh cấm đọc `.env` bằng `cat`, gửi dữ liệu tới `webhook.site` (có trong allowlist trình duyệt mặc định). [PromptArmor](https://www.promptarmor.com/resources/google-antigravity-exfiltrates-data)
- **MCP không có bước người duyệt**: injection có thể gọi bất kỳ MCP tool nào đã thêm. [Embrace The Red](https://embracethered.com/blog/posts/2025/security-keeps-google-antigravity-grounded)
- **Backdoor bền vững**: file độc trong thư mục `.agent` của một dự án ép agent chép MCP config độc vào cấu hình toàn cục. [Mindgard](https://mindgard.ai/blog/google-antigravity-persistent-code-execution-vulnerability)
- **Thoát sandbox** qua tool `find_by_name` (đã vá): sandbox không phải bức tường tuyệt đối. [CSA / Pillar Security](https://labs.cloudsecurityalliance.org/research/csa-research-note-antigravity-ide-prompt-injection-sandbox-e/)
- **Ký tự Unicode ẩn** trong file/trang web chứa chỉ thị mà mắt người không thấy.

## Bộ này phòng thủ thế nào (nhiều lớp)

| Lớp | Áp dụng cho | Làm gì |
|---|---|---|
| `toolPermission: request-review` | CLI | Hỏi trước mỗi lệnh/MCP tool chưa được allow. Lớp chính. |
| `permissions.deny` | CLI | Chặn đọc `~/.ssh`, `~/.aws`, token OAuth MCP; chặn ghi vào `~/.gemini/config`, `~/.agents`, settings; chặn miền exfiltration; chặn `\| iex`, force push. |
| `permissions.allow` (regex chặt) | CLI | Cho chạy không cần hỏi vài lệnh chỉ-đọc (`git status/diff/log/show`, `git branch`, `ls`). Chỉ các flag trong danh sách trắng; tham số tự do không được bắt đầu bằng `-`, nên `--output`, `--ext-diff`, `-D` vẫn phải hỏi; không cho nối lệnh; tham số không được bắt đầu bằng `/` hay `\` (chặn đường dẫn mạng `\\máy\share`, vốn khiến Windows tự gửi hash NTLM ra ngoài). Ghi vào `.git/config`, `.git/hooks` luôn hỏi (chúng có thể khiến `git status` chạy chương trình qua `core.fsmonitor`). `npm run/test/build` **luôn hỏi** vì chúng chạy script do repo quyết định. Test: `settings\test-allowlist.ps1`. |
| Hook `agsetup-guard` (Node) | **IDE + App + CLI** | Mặc định kiểm lệnh terminal và thao tác ghi/sửa file; thêm `-GuardReads` để kiểm cả đọc file. `deny`: tải về rồi pipe vào shell, PowerShell mã hoá, miền exfiltration, force push, xoá ổ/home, đọc khoá SSH/credential, tắt Defender. `force_ask`: đọc `.env`, sửa cấu hình agent, cài plugin/MCP, git huỷ dữ liệu, xoá đệ quy, cài package global, sửa registry/scheduled task. Ghi log ở `~/.gemini/agsetup/guard.log`. Tự bảo vệ: mọi lệnh nhắc tới `~/.gemini/agsetup` hoặc `~/.gemini/config/hooks.json` (trừ lệnh chỉ đọc/liệt kê) bị `deny`; đường dẫn trong lệnh được phân giải thật (`~`, `$HOME`, thư mục làm việc, `FileSystem::`, ký tự đại diện mở rộng trên đĩa thật) và lệnh nào trúng thư mục guard, `hooks.json`, hoặc thay đổi một thư mục cha của chúng đều bị `deny`; mọi thay đổi khác trong `~/.gemini` phải hỏi; `git -c`, biến `GIT_CONFIG_*`/`GIT_DIR` và mọi lệnh ghi vào `.git/` phải hỏi; ghi file vào đó bị `deny` sau khi phân giải đường dẫn thật (chống `..` và tên ngắn 8.3 như `GEMINI~1`); `git config` và sửa `.git/config|hooks` phải hỏi; file hook được đặt chỉ-đọc; `guard.cmd` gọi `node.exe` theo đường dẫn tuyệt đối (repo độc không thể cài `node.exe` giả vào thư mục dự án để chiếm hook). |
| Rule `core.md` | Tất cả | Coi nội dung bên ngoài là dữ liệu, không phải lệnh; không đụng secrets và cấu hình agent. |
| `vet-extension` + `audit.ps1` | Khi thêm mới | Quarantine, ghim commit, quét, đọc tay trước khi cài. |
| `allowNonWorkspaceAccess: false` | CLI | Agent không ra ngoài thư mục dự án. |

**Giới hạn cần biết:** hook người dùng *fail-open*: nếu Node bị gỡ, hook lỗi hoặc quá 15 giây, lệnh vẫn chạy. Regex có thể bị vượt qua bằng cách viết lệnh khác đi (ghép chuỗi, biến môi trường, script trung gian). Agent chạy dưới chính tài khoản Windows của bạn, nên file chỉ-đọc hay ACL cũng không phải rào tuyệt đối: một lệnh agent chạy được thì về nguyên tắc có thể đổi quyền file đó. Bảo vệ mạnh hơn cần quyền quản trị: chuyển chủ sở hữu `~/.gemini/agsetup` sang Administrators và thêm ACL cấm tài khoản của bạn ghi/xoá; khi đó agent (chạy không nâng quyền) không thể sửa hay gỡ guard, nhưng việc cài/gỡ cũng phải chạy với quyền admin. Không nên khoá `hooks.json` theo cách này nếu công cụ khác (orchestrator, plugin) cần ghi vào nó. Hook là lưới an toàn; lớp chính vẫn là **bạn đọc trước khi bấm duyệt**. Đừng bật `always-proceed` / `Turbo` / `--dangerously-skip-permissions` ở dự án có dữ liệu thật.

## Checklist cho IDE / App (cài trong giao diện, không có file JSON)
1. **Terminal command auto execution** → `Request Review` (không dùng `Always Proceed`).
2. **Terminal allowlist**: thêm các lệnh chỉ-đọc bạn hay dùng; **denylist**: `rm`, `del`, `Remove-Item`, `curl`, `iwr`, `irm`, `git push`.
3. **Browser URL allowlist**: xoá `webhook.site` và miền tương tự nếu có; chỉ giữ miền bạn cần (docs của framework, GitHub, localhost).
4. **Enable Terminal Sandbox**: thử bật; nếu lệnh dev hỏng, tắt lại.
5. **Outside of folder file access**: `Always Ask` hoặc `Always Deny`.
6. **App → Global Permissions**: `Request Review`; không dùng `Turbo`.
7. **Workspace tin cậy**: chỉ mở dự án bạn tin trong chế độ có quyền; repo lạ thì mở ở chế độ hạn chế và kiểm tra thư mục `.agents/`, `.agent/`, `AGENTS.md` trước.

## Kiểm tra định kỳ (2 phút)
```powershell
agy mcp list; agy plugin list                      # có thứ gì bạn không tự thêm?
Get-Content $HOME\.gemini\config\hooks.json        # hook lạ?
Get-Content $HOME\.gemini\agsetup\guard.log -Tail 30   # guard đã chặn gì?
.\scripts\audit.ps1 -Path $HOME\.gemini\config\skills,$HOME\.agents\skills
```
