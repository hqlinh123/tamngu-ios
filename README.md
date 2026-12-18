# Tam Ngữ — iOS (SwiftUI · iOS 17 · MVVM + Clean Architecture + Swift Package)

App học tiếng Anh, Nhật, Trung. Giao diện dựng theo mockup trên canvas "App học ngoại ngữ iOS – Mockup".

## Chạy thử

1. Mở **`TamNgu.xcodeproj`** bằng Xcode 16 trở lên. Không cần XcodeGen. Hai package `Packages/Core` và `Packages/Features` đã được khai báo sẵn trong project và tự tải khi mở.
2. Chọn target **TamNgu** → **Signing & Capabilities** → chọn **Team**.
3. Chọn scheme **TamNgu**, chọn một **iPhone Simulator** (iOS 17+), bấm Run.

Nếu Xcode báo "Missing package product", vào **File → Packages → Reset Package Caches**.

## Kiến trúc

Mỗi tầng của Clean Architecture là một module Swift Package riêng, nên trình biên dịch tự chặn các phụ thuộc sai chiều. Ví dụ: một màn hình không thể gọi API trực tiếp, vì module tính năng không được import `DataLayer`.

```
                         ┌──────────────── App (TamNgu.xcodeproj) ────────────────┐
                         │ TamNguApp · AppContainer (chọn Data/Mock) · RouteDestination │
                         └───────┬───────────────────────────────┬────────────────┘
                                 │                               │
          Packages/Features      ▼                               ▼      Packages/Core
 ┌──────────────────────────────────────────┐      ┌──────────────────────────────┐
 │ Onboarding  Auth  Home  Learning  …  (12)│      │ DataLayer ───────┐            │
 │   Views ─▶ ViewModels ─▶ (UseCases)      │      │ (API, DTO,       │            │
 │   Factory: UseCases.make…ViewModel()     │      │  Keychain, IAP)  ▼            │
 │              │                            │      │               Domain          │
 │              ▼                            │      │ MockData ─────▶ (Entity,      │
 │ PresentationKit ── Navigation (Route)     │─────▶│                 UseCase,      │
 │   (ViewState, view dùng chung)            │      │                 protocol)     │
 │              └──────────────────────────────────▶ DesignSystem                  │
 └──────────────────────────────────────────┘      └──────────────────────────────┘
```

| Module | Package | Phụ thuộc | Nội dung |
|---|---|---|---|
| `Domain` | Core | — (chỉ Foundation) | Entity, `DomainError`, protocol Repository/Service, UseCase, struct `UseCases` gom tất cả |
| `DataLayer` | Core | Domain | `APIClient`, `Endpoint`, DTO + mapper, `Remote…Repository`, `TokenStore` (Keychain), `UserDefaultsPreferencesRepository`, StoreKit 2, thông báo, giọng đọc |
| `MockData` | Core | Domain | `SampleData`, `MockRepository`, service giả lập, `UseCases.mock` |
| `DesignSystem` | Core | — | Màu sáng/tối, font, icon, button, card, row, tab bar… |
| `Navigation` | Features | — | `Route`, `SheetRoute`, `Router` |
| `PresentationKit` | Features | Domain, DesignSystem, Navigation, MockData | `ViewState`, `ErrorMessage`, view dùng chung, dữ liệu giữ chỗ, `UseCases.preview` |
| 12 module tính năng | Features | PresentationKit | `Views/`, `ViewModels/`, `Components/`, `Factory/` |
| App | xcodeproj | tất cả | `AppContainer`, `RouteDestination`, `RootView`, `DeepLink`, `AppConfig` |

Quy tắc:
- Module tính năng **không** import `DataLayer` và **không** import lẫn nhau. Chuyển màn bằng `router.push(.route)`.
- `PresentationKit` chỉ lộ ra `UseCases.preview`, nên các module tính năng không thấy `MockData`.
- Mỗi module tính năng tự khai báo cách tạo ViewModel của mình trong `Factory/…ViewModelFactory.swift` (một `extension UseCases`). App và Preview đều gọi qua đây.
- `AppContainer` (trong App) là nơi duy nhất quyết định dùng API thật hay dữ liệu mẫu cho từng repository.

## Cấu trúc thư mục

```
TamNgu.xcodeproj
TamNgu/                              ← target iOS (thư mục đồng bộ của Xcode 16)
├─ App/  TamNguApp.swift · Config/ · DI/AppContainer.swift · Navigation/
├─ Resources/  Assets.xcassets · Fonts/
└─ Info.plist
Packages/
├─ Core/
│  ├─ Package.swift
│  ├─ Sources/Domain/       Entities/ Repositories/ Services/ UseCases/
│  ├─ Sources/DataLayer/    Network/ DTOs/ Repositories/Remote/ Local/ Services/
│  ├─ Sources/MockData/
│  ├─ Sources/DesignSystem/ Tokens/ Components/
│  └─ Tests/DomainTests/
└─ Features/
   ├─ Package.swift
   ├─ Sources/Navigation/
   ├─ Sources/PresentationKit/
   ├─ Sources/<Tính năng>/  Views/ ViewModels/ Components/ Factory/
   └─ Tests/FeatureTests/
Extras/                              Widget và Apple Watch (chưa gắn vào project)
```

12 module tính năng: Onboarding, Auth, Home, Learning, Vocabulary, Reading, Games, Discover, Profile, Payments, ProgressFeature, SystemStates. Có 61 màn hình và 47 ViewModel. Những màn chỉ hiển thị nội dung tĩnh không cần ViewModel.

## Chạy test

Test nằm trong package. Chạy bằng Xcode (chọn scheme `Core-Package` hoặc `Features-Package`, đích là iPhone Simulator, rồi ⌘U) hoặc bằng lệnh:

```bash
cd Packages/Core
xcodebuild test -scheme Core-Package -destination 'platform=iOS Simulator,name=iPhone 16'
cd ../Features
xcodebuild test -scheme Features-Package -destination 'platform=iOS Simulator,name=iPhone 16'
```

Tên scheme có thể khác tuỳ phiên bản Xcode. Xem danh sách bằng `xcodebuild -list`. Không dùng `swift test` trên macOS, vì package chỉ khai báo iOS/watchOS.

## Thêm một màn mới

1. **Domain:** thêm UseCase (và protocol Repository nếu cần), thêm thuộc tính vào `UseCases`.
2. **DataLayer / MockData:** hiện thực Repository.
3. **Module tính năng:** `XViewModel` (`@MainActor @Observable`, nhận UseCase qua `init`), `XView(viewModel:)`, hàm `makeXViewModel()` trong `Factory/`. Nhớ đánh dấu `public` những gì App cần dùng.
4. **Navigation:** thêm `case` vào `Route`. **App:** thêm một dòng trong `RouteDestination`.

Tính năng mới hoàn toàn: thêm tên vào mảng `features` trong `Packages/Features/Package.swift`, rồi thêm product đó vào target TamNgu (**General → Frameworks, Libraries…** → **+**).

## Backend và trang quản trị (CMS)

Repo có thêm hai thư mục chạy độc lập với app iOS:

| Thư mục | Công nghệ | Vai trò |
|---|---|---|
| `backend/` | NestJS 11 · Prisma 6 · PostgreSQL 16 | API quản trị (`/v1/admin/*`, cần đăng nhập) và API cho app (`/v1/content/latest`, `/v1/config`, `/v1/events`) |
| `admin/` | Next.js 15 · React 19 | Web quản trị theo mockup AdminCMS / AdminAnalytics |

### Chạy trên máy

```bash
# 1. Cơ sở dữ liệu (hoặc dùng PostgreSQL có sẵn)
docker run -d --name tamngu-db -e POSTGRES_PASSWORD=postgres -e POSTGRES_DB=tamngu -p 5432:5432 postgres:16

# 2. Backend — http://localhost:4000 (tài liệu API: /docs)
cd backend
cp .env.example .env          # đổi JWT_SECRET và ADMIN_PASSWORD (≥ 10 ký tự)
npm ci
npx prisma migrate deploy     # tạo bảng
npm run db:seed               # tạo tài khoản quản trị đầu tiên + nạp 48 từ, 6 chủ đề, 3 bài đọc từ course.json
npm run start:dev

# 3. Trang quản trị — http://localhost:3000
cd ../admin
cp .env.example .env.local    # API_URL=http://localhost:4000
npm ci
npm run dev
```

Đăng nhập bằng `ADMIN_EMAIL` / `ADMIN_PASSWORD` trong `backend/.env`.

### Trang quản trị có gì

- **Tổng quan**: số liệu chính, việc cần làm (AI chờ duyệt, từ thiếu audio), thao tác gần đây.
- **Bài học**: chủ đề → bài học → từ; thêm, sửa, sắp xếp, chuyển bài; **Xuất bản** thành một phiên bản nội dung (xem trước trước khi xuất bản, có lịch sử).
- **Từ vựng**: tìm kiếm, lọc theo ngôn ngữ/cấp/trạng thái, thêm/sửa từ với câu ví dụ 3 thứ tiếng, đổi trạng thái hàng loạt, nhập/xuất CSV (có chạy thử).
- **Audio**: danh sách từ thiếu phát âm theo từng ngôn ngữ, tải lên/xoá file.
- **Duyệt AI**: hàng đợi nội dung AI tạo — xem trước, sửa, duyệt hoặc từ chối kèm ghi chú.
- **Bài đọc**: báo tam ngữ theo đoạn (câu gốc, cách đọc, nghĩa).
- **Người dùng**: tìm kiếm, cấp/huỷ Premium, khoá tài khoản; danh sách giao dịch.
- **Giáo viên 1-1**: hồ sơ, học phí, lịch học và trạng thái thanh toán.
- **Thống kê**: người học mỗi ngày, tỷ lệ giữ chân D1–D30, phễu chuyển đổi, bài hay bị bỏ dở, doanh thu.
- **Cài đặt**: cấu hình app (lượt AI miễn phí, phiên bản tối thiểu, thông báo bảo trì…), tài khoản quản trị 3 vai trò (Chủ sở hữu / Biên tập / Chỉ xem), nhật ký thao tác.

### App iOS lấy dữ liệu từ backend thế nào

App không còn dùng dữ liệu mẫu: mọi thứ đến từ nội dung trang quản trị xuất bản hoặc từ API.

| Phần | Nguồn |
|---|---|
| Từ vựng, bài học, bài đọc, cặp bẫy Nhật–Trung | `GET /v1/content/latest` — bản trang quản trị xuất bản, lưu xuống máy để học offline; `course.json` trong app chỉ là bản dự phòng khi chưa tải được lần nào |
| Bài tập, trò chơi, luyện viết, bản đồ Hán tự, kiểm tra trình độ, thanh điệu | sinh ngay trên máy từ nội dung ở trên |
| Đăng ký, đăng nhập, quên mật khẩu (mã 6 số qua email) | `POST /v1/auth/*` — token lưu Keychain |
| Tiến độ học | lưu trên máy, tự đồng bộ `GET/PUT /v1/me/progress` (có số phiên bản; hai máy cùng gửi thì gộp, không mất bài nào) |
| Bảng xếp hạng tuần | `GET /v1/leaderboard` |
| Gia sư AI, AI đóng vai | `POST /v1/ai/*` — máy chủ gọi Claude API, giữ hạn mức lượt miễn phí (đặt trong Cài đặt của CMS) |
| Giáo viên 1-1 | `GET /v1/tutors`, giờ trống theo lịch rảnh trong CMS, `POST /v1/bookings` → MoMo / ZaloPay / VNPay |
| Premium | StoreKit 2; giao dịch gửi `POST /v1/me/purchases/apple`, máy chủ xác minh chữ ký Apple rồi gắn Premium vào tài khoản |
| Lịch sử giao dịch | `GET /v1/me/payments` |
| Thống kê cho CMS | `POST /v1/events` (mã thiết bị ngẫu nhiên) |
| Tra chữ viết tay | Vision của Apple, nhận dạng ngay trên máy |

Khi phát triển, trỏ app về backend trên máy: **Edit Scheme ▸ Run ▸ Arguments ▸ Environment Variables** thêm `TN_API_URL = http://localhost:4000/v1` (chỉ có hiệu lực ở bản Debug).

### Biến môi trường backend cho các dịch vụ ngoài

| Biến | Dùng cho |
|---|---|
| `MAIL_WEBHOOK_URL`, `MAIL_WEBHOOK_TOKEN` | gửi mã đặt lại mật khẩu (POST `{to, subject, text}` tới dịch vụ gửi mail của bạn). Không đặt thì chỉ ghi log |
| `ANTHROPIC_API_KEY`, `ANTHROPIC_MODEL` | gia sư AI / AI đóng vai |
| `VNPAY_TMN_CODE`, `VNPAY_SECRET`, `VNPAY_URL` | VNPay (QR + thẻ). IPN: `GET {PUBLIC_BASE_URL}/v1/payments/vnpay/ipn` |
| `MOMO_PARTNER_CODE`, `MOMO_ACCESS_KEY`, `MOMO_SECRET_KEY`, `MOMO_ENDPOINT` | MoMo. IPN: `POST /v1/payments/momo/ipn` |
| `ZALOPAY_APP_ID`, `ZALOPAY_KEY1`, `ZALOPAY_KEY2`, `ZALOPAY_ENDPOINT` | ZaloPay. Callback: `POST /v1/payments/zalopay/callback` |
| `PAYMENT_SANDBOX=1` | chế độ thử: đặt lịch xong coi như đã thanh toán, không gọi cổng nào (tự tắt khi `NODE_ENV=production`) |
| `APPLE_ROOT_CA_PATH`, `APPLE_BUNDLE_ID`, `APPLE_ALLOW_SANDBOX` | xác minh giao dịch App Store. Tải chứng chỉ gốc **Apple Root CA - G3** ở apple.com/certificateauthority |

### Kiểm thử tự động

Workflow **Backend & Admin CI** (`.github/workflows/web.yml`) chạy trên PostgreSQL thật: kiểm tra migration khớp schema, type-check, build, 54 test e2e cho backend (gồm đăng ký/đăng nhập, đồng bộ tiến độ, đặt lịch, chữ ký VNPay/MoMo/ZaloPay, xác minh App Store bằng chuỗi chứng chỉ thử, hạn mức AI); type-check, test và build cho trang quản trị. Đổi `schema.prisma` thì tạo migration mới bằng `npx prisma migrate dev --name <tên>`.

## Thanh toán (chỉ phát hành tại Việt Nam)

- **Premium:** chỉ dùng In-App Purchase (`StoreKitPurchaseService`). Tạo product `vn.tamngu.premium.yearly / .monthly / .family` trong App Store Connect.
- **Học 1-1 với giáo viên:** thanh toán MoMo/ZaloPay/VNPay (`BookTutorSessionUseCase`).
- Trong app không nhắc tới giá bán trên web.

## Font

Chép file `.ttf` của Be Vietnam Pro, Noto Sans JP và Noto Sans SC (Google Fonts) vào `TamNgu/Resources/Fonts/`. Tên file phải khớp `UIAppFonts` trong `TamNgu/Info.plist`. Nếu thiếu font, app tự dùng font hệ thống.

## Widget và Apple Watch

Code nằm trong `Extras/`. Thêm target bằng **File → New → Target → Widget Extension** (hoặc **watchOS → App**), chép code vào, rồi thêm product `DesignSystem` và `Domain` cho target mới. Bật App Group `group.vn.tamngu` cho app và widget.

## Ghi chú

- Code được viết trên Linux nên **chưa build bằng Xcode**. Đã kiểm tra tự động:
  - cú pháp của toàn bộ 206 file Swift;
  - file `project.pbxproj` đọc được;
  - kiểu dùng chéo giữa các module đều là `public`;
  - các module tính năng không import lẫn nhau;
  - mọi `viewModel.x` trong View đều có trong ViewModel tương ứng.

  Lần build đầu vẫn có thể còn vài lỗi nhỏ, thường là thiếu `public` hoặc lệch kiểu dữ liệu.
- Swift language mode 5.
