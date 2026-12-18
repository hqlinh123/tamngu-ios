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

## Nối backend thật

- Đổi `AppConfig.useMockData = false`. `AppContainer` sẽ dùng `RemoteAuthRepository` và `RemoteVocabularyRepository` (đã viết sẵn).
- Các repository còn lại viết theo cùng mẫu: `Remote…Repository` + DTO + `Endpoint`, đặt trong `DataLayer`.
- Lỗi mạng được `APIClient` đổi thành `DomainError.offline / .unauthorized / .server`, nên Presentation không cần biết tới DataLayer.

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
