<div align="center">

# antigravity-kit

### Bộ cấu hình giúp Google Antigravity làm việc hiệu quả, tiết kiệm token và an toàn hơn

*A token-lean, security-first configuration kit for Google Antigravity (IDE, App and the `agy` CLI) on Windows.*

<br>

![Platform](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D6?style=for-the-badge&logo=windows&logoColor=white)
![Node](https://img.shields.io/badge/Node.js-%E2%89%A518-339933?style=for-the-badge&logo=nodedotjs&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?style=for-the-badge&logo=powershell&logoColor=white)
<br>
![Tests](https://img.shields.io/badge/tests-167%20passing-2EA44F?style=for-the-badge)
![Dependencies](https://img.shields.io/badge/dependencies-0-blue?style=for-the-badge)
![Admin](https://img.shields.io/badge/admin%20rights-not%20required-8957E5?style=for-the-badge)

<br>

[**Cài đặt nhanh**](#cài-đặt-nhanh) ·
[**Tính năng**](#tính-năng) ·
[**Bảo mật**](#mô-hình-bảo-mật) ·
[**Tài liệu**](#tài-liệu)

</div>

---

## Mục lục

- [Tổng quan](#tổng-quan)
- [Tính năng](#tính-năng)
- [Yêu cầu](#yêu-cầu)
- [Cài đặt nhanh](#cài-đặt-nhanh)
- [Tuỳ chọn cài đặt](#tuỳ-chọn-cài-đặt)
- [Gỡ cài đặt](#gỡ-cài-đặt)
- [Mô hình bảo mật](#mô-hình-bảo-mật)
- [Cấu trúc thư mục](#cấu-trúc-thư-mục)
- [Thêm skill, plugin hoặc MCP mới](#thêm-skill-plugin-hoặc-mcp-mới)
- [Giới hạn đã biết](#giới-hạn-đã-biết)
- [Tài liệu](#tài-liệu)
- [Ghi công](#ghi-công)

## Tổng quan

Antigravity cho phép agent đọc, ghi file và chạy lệnh terminal trên máy của bạn. Cấu hình mặc định ưu tiên sự tiện lợi, trong khi nhiều nghiên cứu bảo mật đã chỉ ra agent có thể bị *prompt injection* điều khiển để đọc secrets, gửi dữ liệu ra ngoài hoặc cài cấu hình độc hại.

**antigravity-kit** giải quyết hai việc cùng lúc:

| | Mục tiêu | Cách làm |
|:---:|---|---|
| ⚡ | **Làm việc hiệu quả, ít tốn token** | Rules ngắn gọn luôn bật (~1.100 token), hạn chế vòng thử-sai và câu trả lời dài dòng, skills được chọn lọc thay cho workflow đã lỗi thời. |
| 🛡️ | **An toàn hơn khi agent chạy lệnh** | Guard hook chặn lệnh nguy hiểm, quyền CLI chặt chẽ, quy trình kiểm tra mã độc trước khi cài bất kỳ extension nào. |

> [!NOTE]
> Mọi thay đổi đều **xem trước được**, **tự sao lưu** và **gỡ được hoàn toàn**. Bộ kit chỉ ghi vào `~/.gemini`. Nó **không** cần quyền admin và **không** chạm vào file hệ thống, registry hay quyền truy cập file.

## Tính năng

<table>
<tr>
<td width="50%" valign="top">

#### 🛡️ Guard hook
Hook `PreToolUse` viết bằng Node, không dependency, áp dụng cho **cả IDE, App và CLI**.

- **Chặn:** tải mã rồi thực thi, PowerShell mã hoá, gửi dữ liệu ra endpoint lạ, `git push --force`, xoá ổ đĩa, đọc khoá SSH/credential, tắt Defender
- **Hỏi lại:** đọc `.env`, sửa cấu hình agent hoặc git, cài plugin/MCP, xoá đệ quy
- **Tự bảo vệ:** phân giải đường dẫn thật (`~`, biến môi trường, ký tự đại diện) để chặn mọi lệnh nhắm vào chính nó

</td>
<td width="50%" valign="top">

#### 🔐 Quyền CLI
- `request-review` mặc định: agent hỏi trước mỗi lệnh lạ
- 19 luật `deny` cho thư mục nhạy cảm và cấu hình agent
- `allow` chỉ cho một số lệnh chỉ-đọc (`git status`, `git log`, `dir`…) với flag nằm trong danh sách trắng

#### 📏 Rules luôn bật
- `core`: trả lời ngắn gọn, hạn chế thử-sai, nguyên tắc an toàn
- `ponytail`: viết lượng code tối thiểu đủ giải quyết vấn đề

</td>
</tr>
<tr>
<td width="50%" valign="top">

#### 🧩 Skills
- `ponytail-review`, `ponytail-audit`, `ponytail-debt`
- `vet-extension`: quy trình kiểm tra một extension trước khi cài
- Tuỳ chọn đưa bộ skill [mattpocock/skills](https://github.com/mattpocock/skills) vào IDE

</td>
<td width="50%" valign="top">

#### 🧰 Công cụ đi kèm
| Script | Việc làm |
|---|---|
| `install` / `uninstall` | Cài, gỡ theo manifest |
| `backup` | Sao lưu cấu hình hiện tại |
| `audit` | Quét mã độc tĩnh |
| `measure` | Ước tính chi phí token cố định |

</td>
</tr>
</table>

Kèm theo **mẫu dự án**: `AGENTS.md`, rule theo glob và `mcp_config.json` riêng cho từng dự án.

## Yêu cầu

| Thành phần | Phiên bản |
|---|---|
| Hệ điều hành | Windows 10 hoặc 11 |
| Antigravity | IDE/App và/hoặc CLI `agy` |
| Node.js | 18 trở lên, có trong `PATH` |
| PowerShell | 5.1 trở lên (có sẵn trên Windows) |

## Cài đặt nhanh

```mermaid
flowchart LR
    A["🧪 Chạy test"] --> B["👀 Xem trước<br/>(không ghi gì)"]
    B --> C["💾 Tự sao lưu"]
    C --> D["✅ Cài đặt<br/>-Apply"]
    D -.->|"đổi ý"| E["↩️ uninstall.ps1"]
```

```powershell
git clone https://github.com/nhatminh104/antigravity-kit.git
cd antigravity-kit

# 1. Chạy bộ kiểm thử
powershell -ExecutionPolicy Bypass -File .\hooks\test-guard.ps1
powershell -ExecutionPolicy Bypass -File .\settings\test-allowlist.ps1

# 2. Xem trước các thay đổi (không ghi gì)
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1

# 3. Cài đặt (tự động sao lưu trước khi ghi)
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -Apply
```

> [!IMPORTANT]
> Sau khi cài, hãy **khởi động lại** Antigravity IDE/App và mọi phiên `agy` đang chạy. Sau đó làm theo [checklist cấu hình giao diện IDE/App](docs/BAO-MAT.md#checklist-cho-ide--app-cài-trong-giao-diện-không-có-file-json), vì IDE không lưu cài đặt bảo mật trong file.

> [!TIP]
> Trình cài đặt **không ghi đè** cấu hình hiện có. Các khoá như `model`, `trustedWorkspaces` và hook của công cụ khác được giữ nguyên. Chạy lại `install.ps1` nhiều lần vẫn an toàn.

## Tuỳ chọn cài đặt

| Tham số | Tác dụng |
|---|---|
| `-Apply` | Thực hiện cài đặt. Không có tham số này, script chỉ in kế hoạch. |
| `-LinkSkillsForIde` | IDE không đọc `~/.agents/skills` (nơi `npx skills add` cài skill). Tham số này tạo junction trong `~/.gemini/config/skills` để IDE cũng nhận các skill đó. |
| `-GuardReads` | Guard kiểm tra cả thao tác đọc file (bảo vệ khoá SSH trong IDE). Thêm khoảng 0,3 giây cho mỗi lần đọc. |
| `-EnableSandbox` | Bật sandbox terminal cho CLI. Nên thử trước một phiên với `agy --sandbox`. |
| `-NoPonytail` | Không cài rule và skill Ponytail. |

<details>
<summary><b>Ví dụ: cài đầy đủ, kèm skill cho IDE</b></summary>

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -LinkSkillsForIde -Apply
```

</details>

## Gỡ cài đặt

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1          # xem trước
powershell -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1 -Apply   # gỡ
```

Script chỉ gỡ đúng những gì được ghi trong manifest `~/.gemini/agsetup/installed.json`:

- ✔️ Xoá rules, skills, junction và guard hook do bộ kit tạo (skill gốc mà junction trỏ tới được giữ nguyên)
- ✔️ Gỡ đúng các quy tắc quyền do bộ kit thêm, **giữ lại** quy tắc bạn tự thêm sau khi cài
- ✔️ Chỉ trả giá trị cài đặt về như cũ nếu bạn chưa tự đổi nó

Bản sao lưu đầy đủ của mỗi lần cài hoặc gỡ nằm trong `~/.gemini/agsetup-backups/`.

## Mô hình bảo mật

```mermaid
flowchart TB
    U["👤 Bạn duyệt lệnh<br/><i>request-review</i>"]:::main
    P["🔐 Quyền CLI<br/><i>allow / ask / deny</i>"]
    G["🛡️ Guard hook<br/><i>IDE · App · CLI</i>"]
    R["📏 Rules<br/><i>nội dung ngoài là dữ liệu, không phải lệnh</i>"]
    V["🔍 Kiểm tra extension<br/><i>quarantine · quét · đọc tay · ghim commit</i>"]
    U --- P --- G --- R --- V
    classDef main fill:#2EA44F,color:#fff,stroke:#2EA44F
```

| # | Lớp | Vai trò |
|:---:|---|---|
| 1 | **Bạn duyệt lệnh** (`toolPermission: request-review`) | Lớp chính: agent phải hỏi trước mỗi lệnh chưa được cho phép |
| 2 | **Quyền CLI** (`permissions.deny/ask/allow`) | Do chính Antigravity CLI thực thi |
| 3 | **Guard hook** | Áp dụng cho mọi bề mặt, kể cả IDE vốn không có file cấu hình quyền |
| 4 | **Rules** | Hướng dẫn agent coi nội dung bên ngoài là dữ liệu, không phải chỉ thị |
| 5 | **Kiểm tra extension** | Quarantine, quét tĩnh, đọc thủ công, ghim commit |

Chi tiết từng mối đe doạ đã được công bố và cách bộ này xử lý: [docs/BAO-MAT.md](docs/BAO-MAT.md).

> [!WARNING]
> Đừng bật `always-proceed`, `Turbo` hay chế độ bỏ qua duyệt lệnh ở dự án có dữ liệu thật. Lớp bảo vệ quan trọng nhất là **bạn đọc lệnh trước khi bấm duyệt**.

## Cấu trúc thư mục

```text
antigravity-kit/
├── hooks/              Guard hook (guard.js, guard.cmd) và bộ kiểm thử
├── settings/           Quyền CLI và bộ kiểm thử allowlist
├── rules/global/       Rules luôn bật
├── skills/
│   ├── custom/         Skill viết riêng cho bộ này
│   └── ponytail/       Skill vendored từ Ponytail (MIT)
├── scripts/            install, uninstall, backup, audit, measure
├── mcp/                Hướng dẫn và mẫu cấu hình MCP
├── templates/project/  Mẫu cấu hình cho một dự án mới
├── vetted/SOURCES.md   Nguồn bên thứ ba đã kiểm tra, kèm commit được ghim
└── docs/               Phân tích, bảo mật, thói quen tiết kiệm token
```

## Thêm skill, plugin hoặc MCP mới

1. Gọi `/vet-extension <url>` trong Antigravity, hoặc clone vào một thư mục tạm và chạy `.\scripts\audit.ps1 -Path <thư-mục>`.
2. Đọc thủ công mọi file mà Antigravity sẽ nạp. Kết quả quét sạch không đồng nghĩa với an toàn.
3. Ghi kết luận và commit được ghim vào `vetted/SOURCES.md`.
4. Đặt MCP theo từng dự án (`.agents/mcp_config.json`) và giới hạn bằng `enabledTools`. Xem [mcp/README.md](mcp/README.md).
5. Chạy `.\scripts\measure.ps1` để kiểm tra chi phí token thay đổi.

## Giới hạn đã biết

- Hook của người dùng hoạt động theo cơ chế *fail-open*: nếu Node bị gỡ, hook lỗi hoặc vượt thời gian chờ, lệnh vẫn được thực thi.
- Guard dựa trên so khớp mẫu, nên có thể bị vượt qua bằng cách viết lệnh khác đi (ghép chuỗi, script trung gian…). Guard là **lưới an toàn**, không thay thế việc đọc kỹ lệnh trước khi duyệt.
- Agent chạy dưới tài khoản Windows của người dùng, vì vậy thuộc tính chỉ-đọc không phải rào chắn tuyệt đối. Bộ kit cố ý không dùng ACL hay quyền admin.
- Một số chi tiết chưa được tài liệu chính thức xác nhận; xem [docs/PHAN-TICH.md](docs/PHAN-TICH.md#4-những-điều-chưa-xác-nhận-được).

## Tài liệu

| Tài liệu | Nội dung |
|---|---|
| 📊 [PHAN-TICH.md](docs/PHAN-TICH.md) | Antigravity đọc cấu hình từ đâu và tốn token ở đâu |
| 🛡️ [BAO-MAT.md](docs/BAO-MAT.md) | Mối đe doạ, các lớp phòng thủ, checklist IDE/App |
| ⚡ [THOI-QUEN-TOKEN.md](docs/THOI-QUEN-TOKEN.md) | Thói quen làm việc tiết kiệm token |
| 🔌 [mcp/README.md](mcp/README.md) | Cấu hình MCP an toàn |

## Ghi công

- [**Ponytail**](https://github.com/DietrichGebert/ponytail) của Dietrich Gebert (MIT): rule và skill review/audit/debt được vendor tại commit `c018488`. Giấy phép: [skills/ponytail/LICENSE](skills/ponytail/LICENSE).
- [**mattpocock/skills**](https://github.com/mattpocock/skills): tương thích qua tuỳ chọn `-LinkSkillsForIde`; không phân phối lại trong repo này.
- Tài liệu chính thức của [**Google Antigravity**](https://antigravity.google/docs).

<div align="center">
<br>
<sub>Được xây dựng cho nhu cầu cá nhân · Mọi đóng góp và góp ý đều được hoan nghênh qua Issues</sub>
</div>
