# me-chi-duong: chỉ đường xe máy lên Huawei Watch GT 4 — thiết kế

Ngày: 2026-12-01 · Trạng thái: đã duyệt

## 1. Vì sao làm

Chủ app đi **xe máy**, dùng **iPhone 13** + **Huawei Watch GT 4**. Muốn liếc cổ tay
là thấy **mũi tên rẽ, số mét còn lại và bản đồ** — không phải móc điện thoại ra.

Huawei đã có tính năng này (Petal Maps "collaborative navigation") nhưng **chỉ chạy
khi đồng hồ ghép với điện thoại Android**; với iPhone thì không có. App này lấp đúng
khoảng trống đó. Dùng cá nhân, không phát hành công khai.

## 2. Mục tiêu / không làm / coi là thất bại

**Mục tiêu**
- Chọn điểm đến trên iPhone → bấm Đi → bỏ điện thoại vào túi.
- Đồng hồ hiện: mũi tên hướng rẽ kế tiếp, số mét tới khúc rẽ, tên đường, và nét vẽ
  lộ trình phía trước có chấm vị trí của mình (heading-up — phía trước luôn ở trên).
- Đồng hồ rung khi sắp tới khúc rẽ.
- Không dẫn lên **cao tốc** (cấm xe máy).
- Đi lệch đường thì tự tính lại.

**Không làm (bản này)**
- Không có ảnh bản đồ thật trên đồng hồ (không tên phố/đường xung quanh) — xem §4.
- Không dẫn đường độc lập trên đồng hồ (GT 4 không có).
- Không giọng nói, không tránh kẹt xe thời gian thực, không lưu lịch sử, không đồng bộ.
- Không Android, không đồng hồ khác.
- Không phát hành công khai: app iPhone cài bằng Xcode; app đồng hồ chỉ lên AppGallery
  dạng thử nghiệm riêng (không có cách cài khác vì chủ app không có máy Android).

**Thất bại dù "chạy được"**
- Điện thoại khoá màn hình trong túi là đồng hồ đứng hình / ngừng cập nhật.
- Mũi tên hay số mét trễ đến mức qua ngã rẽ rồi mới báo.
- Dẫn xe máy lên cao tốc.
- Ngốn pin đồng hồ/điện thoại đến mức không đi hết một chuyến ~1 giờ.

## 3. Ràng buộc đã kiểm chứng

| Ràng buộc | Nguồn |
|---|---|
| Petal Maps watch nav **không hỗ trợ iOS** | consumer.huawei.com/ph/support/content/en-us15954950 |
| GT 4 là "lite wearable": app bên thứ ba viết bằng **JS (ArkUI-lite)** qua DevEco Studio, không Flutter/Android | Huawei Wear Engine docs |
| Có **WearEngineSDK cho iOS** chính thức (bản 1.0.0.304, 05/2026), cần Huawei Health ≥ 15.0.10.315; nhúng thủ công `.framework` + `.bundle` (không SPM/CocoaPods) | developer.huawei.com …integrated-sdk-ios-0000001921071177 |
| iOS SDK chỉ có **P2P message, tối đa 1 KB/tin**; **không gửi file** | …phone-send-message-ios-0000001875158886 |
| Phải đăng ký Huawei developer + xin quyền Wear Engine (chọn "iOS app"), **duyệt 1–2 tuần**; tài khoản **cá nhân** được ghi là chỉ chắc chắn có "basic device info + message notification" | …applying-wearengine-ios-0000001935664117 |
| Bảng thiết bị ghi "WATCH GT 3 **and later models**" — GT 4 suy ra, không ghi đích danh | …service-introduction-0000000000018585 |
| Người dùng phải cấp quyền qua app Huawei Health (redirect URL scheme) trước khi gửi tin | …request-user-authorization-ios-0000001920933293 |
| Apple MapKit **không có** chế độ xe máy, nhưng có `highwayPreference = .avoid` (iOS 16+) để né cao tốc; miễn phí, không cần key | Apple MapKit docs |
| `MKRoute.Step` **không trả loại rẽ** (chỉ có câu hướng dẫn, khoảng cách, polyline) | Apple MapKit docs |
| Chủ app **không dùng Google** (không bật billing Google Cloud) | chủ app chọn |
| Chủ app **không có điện thoại Android** → app đồng hồ cài qua **AppGallery bản thử nghiệm riêng** | chủ app chọn |
| Chủ app **đã có tài khoản Huawei Developer cá nhân** | chủ app |
| Huawei Health trên iPhone chuyển tiếp thông báo iOS sang GT 4 kèm rung | hành vi sẵn có của Health app |
| Ký iOS: team trả phí, bundle id dạng `ai.autonomous.*` | quy ước các app khác của chủ app |

## 4. Cách làm đã cân nhắc

| | Mô tả | Được | Mất |
|---|---|---|---|
| **A — Wear Engine** (chọn) | App iPhone tính đường + bám GPS, gửi tin ≤1 KB xuống app JS trên đồng hồ; đồng hồ tự vẽ mũi tên, số mét, nét lộ trình | Đủ cả 3 thứ muốn thấy | Phụ thuộc Huawei duyệt quyền P2P; nhiều điểm chưa kiểm chứng (§7) |
| **B — Thông báo** (làm kèm) | App iPhone bắn thông báo local ở mỗi khúc rẽ; Huawei Health chuyển sang đồng hồ | Không cần Huawei duyệt, không cần app đồng hồ, dùng được ngay | Chỉ một dòng chữ + rung, không map, không đếm mét liên tục |
| Ảnh bản đồ trên đồng hồ | Render tile ảnh rồi đẩy xuống | Bản đồ thật | **Không khả thi**: iOS SDK không gửi file, tin 1 KB |

**Chủ app chọn: A, và làm cả B.** B làm trước để có cái dùng ngay trong thời gian chờ
Huawei duyệt, và giữ lại làm chế độ dự phòng khi đồng hồ mất kết nối.
**Nếu Huawei từ chối quyền P2P: dừng ở B** — B là sản phẩm cuối, không làm tiếp app
đồng hồ (chủ app chọn).

**Nguồn tính đường** (chủ app không dùng Google): *quyết định của Claude* — Apple MapKit
`MKDirections`, `transportType = .automobile`, `highwayPreference = .avoid`. Miễn phí, không
key. Đánh đổi: đi theo luật ô tô nên đôi khi vòng xa hơn đường xe máy đi được (phố cấm
ô tô, hẻm). `RouteService` để sau một protocol, sau này thay được bằng router có chế độ
xe máy (vd GraphHopper `scooter`, Vietmap) mà không đụng phần còn lại.

## 5. Thiết kế

### 5.1 Repo

- Repo GitHub mới **`ngochuy13/me-chi-duong`** (private), clone tại
  `~/WorkPlace/GroupMe/me-chi-duong`, gắn làm submodule của GroupMe như 4 app kia.
  *(quyết định của Claude — chủ app sửa được)*
- Cấu trúc:
  ```
  me-chi-duong/
    ios/        app iPhone — Swift/SwiftUI, project sinh bằng XcodeGen (project.yml)
    watch/      app đồng hồ — DevEco Studio, JS lite wearable
    docs/       spec, plan, giao thức tin nhắn
  ```

### 5.2 App iPhone (Swift/SwiftUI)

*Swift thuần thay vì Flutter là quyết định của Claude:* phần nặng đều là API riêng iOS
(WearEngineSDK dạng Obj-C framework, CoreLocation chạy nền, notification) — Flutter chỉ
thêm lớp platform channel mà không lợi gì.

Màn hình (tiếng Việt):
1. **Tìm điểm đến** — ô tìm kiếm (MapKit `MKLocalSearch`, miễn phí), danh sách kết quả.
2. **Xem lộ trình** — bản đồ MapKit vẽ đường, tổng km/phút, nút **Đi**.
3. **Đang dẫn đường** — mũi tên + số mét + tên đường to (giống đồng hồ), trạng thái
   kết nối đồng hồ, nút Dừng.
4. **Cài đặt** — chế độ gửi: Đồng hồ (Wear Engine) / Thông báo / Cả hai (**mặc định: Cả
   hai** — nếu app đồng hồ bị tắt giữa chuyến thì vẫn còn thông báo; *quyết định của Claude*);
   không có ô nhập key nào.

Các phần:
- `RouteService` (protocol) + `MapKitRouteService` — `MKDirections` như §4, lấy polyline
  + các bước (câu hướng dẫn, khoảng cách). Vì MapKit không trả loại rẽ, **mã mũi tên
  suy ra từ hình học**: góc giữa hướng đi trước và sau điểm đầu mỗi bước → thẳng/chếch/
  rẽ/quay đầu. Tên đường lấy từ câu hướng dẫn của bước.
- `NavigationEngine` — nhận vị trí GPS, chiếu lên polyline để biết đã đi tới đâu, tính
  số mét tới khúc rẽ kế tiếp, phát hiện lệch đường (> ~40 m quá vài giây) → gọi
  `RouteService` tính lại. Logic thuần, có unit test bằng tuyến GPS giả.
- `LocationService` — CoreLocation, quyền "Luôn cho phép"/background location,
  `activityType = .automotiveNavigation`.
- `WatchLink` (cách A) — bọc WearEngineSDK: xin quyền qua Health, tìm thiết bị, gửi tin.
- `NotifyLink` (cách B) — local notification theo ngưỡng (vd 300 m, 100 m, "rẽ ngay").
- Cả hai cùng nhận một `NavState` từ engine → dễ bật/tắt từng đường.

### 5.3 Giao thức tin nhắn iPhone → đồng hồ (≤ 1 KB/tin, JSON)

Điện thoại làm hết phần tính toán; đồng hồ chỉ vẽ.

```jsonc
{"t":"turn","a":"L","d":200,"n":"Lê Lợi"}         // mũi tên, mét, tên đường
{"t":"path","p":[[0,0],[0,-40],[-35,-80],...]}    // điểm lộ trình phía trước, đã quay
                                                   // heading-up, đơn vị = pixel màn hình
{"t":"end"} {"t":"reroute"} {"t":"lost"}           // tới nơi / đang tính lại / mất GPS
```

- Mã mũi tên: `S` thẳng, `L`/`R` rẽ, `SL`/`SR` chếch, `UL`/`UR` quay đầu, `RB` vòng xuyến…
- `turn` gửi khi đổi bước hoặc số mét đổi ≥ 10 m; `path` gửi ~2 giây/lần, lộ trình
  ~300 m phía trước, rút gọn (Douglas-Peucker) để vừa 1 KB.

### 5.4 App đồng hồ (JS lite wearable)

- Một trang tròn 466×466: nửa trên mũi tên + số mét + tên đường; nửa dưới `canvas` vẽ
  nét lộ trình + chấm vị trí cố định ở giữa-dưới.
- Mũi tên là ảnh PNG có sẵn trong app (mỗi mã một ảnh).
- Rung khi `d` vượt ngưỡng 300 m / 100 m / 30 m.
- Giữ màn hình sáng khi đang dẫn đường (cân nhắc pin — xem §7).
- Không nhận tin > 10 giây → hiện "Mất kết nối điện thoại".
- **Không bắt mở tay trước chuyến:** iOS SDK cho phép điện thoại `ping` để **mở app trên
  đồng hồ** (chỉ chiều điện thoại → đồng hồ). Bấm Đi trên iPhone sẽ ping mở app đồng hồ;
  nếu app bị tắt giữa chuyến thì ping lại. Ping thất bại → vẫn còn thông báo (cách B).

### 5.5 Thứ tự làm

1. **Nộp đơn Wear Engine ngay** (tài khoản cá nhân sẵn có, quyền P2P "Communications
   management", chọn iOS app) — chủ app tự nộp, Claude soạn sẵn nội dung đơn.
2. **App iPhone + cách B** → dùng được thật trên xe máy.
3. **Kiểm chứng (spike, vứt đi được)** khi Huawei duyệt: đưa app JS "hello" có `canvas`
   lên AppGallery thử nghiệm riêng và cài vào GT 4; gửi 1 tin từ iPhone xuống khi app
   iPhone ở nền.
4. **App đồng hồ + cách A** nếu spike qua.

### 5.6 Kiểm thử *(quyết định của Claude)*

- Logic (`NavigationEngine`, rút gọn polyline, đóng gói tin ≤1 KB) có unit test chạy trên
  Mac, dùng tuyến GPS giả phát lại từ file.
- App iPhone ghi log chuyến đi (vị trí, bước, tin đã gửi, lỗi gửi) ra file, xuất được qua
  Share sheet để xem lại sau chuyến.
- Thử trên đường do chủ app làm, theo các mốc: sau mỗi spike, sau bước 2, sau bước 3.

## 6. Để người làm tự quyết

Bố cục chi tiết, màu, kích thước chữ; thuật toán chiếu lên polyline; ngưỡng rung/lệch
đường cụ thể (miễn hợp lý cho xe máy trong phố); tần suất gửi tin; cách tổ chức file.

## 7. Rủi ro chưa kiểm chứng (phải spike trước)

1. Tài khoản Huawei **cá nhân** có được cấp quyền P2P không. Không → dừng ở cách B.
2. AppGallery có nhận app lite wearable dạng **thử nghiệm riêng** không, và mỗi lần sửa
   phải chờ duyệt bao lâu (vòng lặp sửa–thử trên đồng hồ sẽ chậm).
3. WearEngineSDK iOS có **gửi được khi app iPhone ở nền** (màn hình khoá, trong túi) không.
   Không → *quyết định của Claude:* thêm tuỳ chọn "giữ màn hình điện thoại sáng (tối mờ)"
   khi dẫn đường; cách B vẫn chạy nền bình thường.
4. `canvas` có trên lite wearable GT 4 không. Không → vẽ bằng `chart` dạng line hoặc
   chỉ hiện mũi tên + mét.
5. Giới hạn tần suất gửi tin của Wear Engine.
6. Pin đồng hồ khi giữ màn hình sáng cả giờ.
7. Lộ trình MapKit ở VN: chất lượng câu hướng dẫn tiếng Việt và độ chính xác của mũi
   tên suy từ hình học — kiểm bằng log chuyến đi thật ở bước 2.
