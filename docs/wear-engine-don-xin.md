# Đơn xin Huawei Wear Engine (iOS app)

Mục tiêu: xin quyền để app iPhone **Mẹ Chỉ Đường** gửi tin P2P xuống app JS trên Huawei Watch GT 4 (cách A trong [thiết kế](superpowers/specs/2026-12-01-me-chi-duong-design.md)). Chủ app tự nộp; tài liệu này chỉ soạn sẵn nội dung. Huawei duyệt khoảng 1–2 tuần.

## Thông tin dùng trong đơn

| Mục | Giá trị |
|---|---|
| Loại app | iOS app (app chạy trên điện thoại, không phải app đồng hồ) |
| Tên app | Mẹ Chỉ Đường |
| Bundle ID | `ai.autonomous.mechiduong` |
| Callback scheme URL | `mechiduong://wearengine` |
| Quyền chọn | **Device manager** (DEVICE_MANAGER, thông tin thiết bị cơ bản) và **Communications management** (gửi/nhận tin P2P) |

## Các bước trên developer.huawei.com

Đã đối chiếu với trang "Applying for Wear Engine" của Huawei (iOS) ngày 2026-12-01. Mục nào ghi "(tên mục có thể khác)" là chưa xác nhận được.

1. Đăng nhập [developer.huawei.com](https://developer.huawei.com) bằng tài khoản Huawei Developer, vào **Console**. Tài khoản cần xác minh danh tính và đã bật dịch vụ HUAWEI ID (tên mục có thể khác).
2. Vào **App services → Wear Engine**.
3. Bấm **Apply for Wear Engine**, đồng ý thoả thuận. Màn hình xin quyền dữ liệu hiện ra.
4. Chọn loại **iOS app**, chọn sản phẩm đồng hồ (tên mục có thể khác), tick hai quyền: Device manager và Communications management (P2P). Quyền xin cho app điện thoại; app đồng hồ không cần xin riêng (chưa xác minh).
5. Điền **Callback scheme URL**: `mechiduong://wearengine`. Scheme này phải được khai báo trong app iPhone (xem "Việc còn thiếu trong app" dưới đây). Bundle ID `ai.autonomous.mechiduong` điền ở mục thông tin app nếu console có ô này (tên mục có thể khác).
6. Mỗi quyền một dòng ở bảng **Data permissions**; ở **Data usage description** dán đoạn mô tả tiếng Anh bên dưới. Huawei cung cấp mẫu Excel cho developer cá nhân/doanh nghiệp; dùng mẫu cá nhân nếu bắt buộc.
7. **User authorization path description**: chụp màn hình app khi xin cấp quyền qua Huawei Health và mô tả các bước. Ảnh **Data display path** là tuỳ chọn.
8. Chọn có hiện logo HUAWEI ở màn hình cấp quyền hay không, rồi **Submit**.
9. Chờ duyệt. Hồ sơ thiếu hoặc không đạt sẽ bị từ chối; sửa bằng **Modify** rồi nộp lại.
10. Sau khi duyệt, console cấp **scheme secret**. Cần đủ ba thứ để gọi SDK: App ID, scheme URL, scheme secret. Cất secret ở nơi an toàn, không commit vào repo.

## Mô tả mục đích (Data usage description, tiếng Anh)

> **App**: Mẹ Chỉ Đường (bundle ID `ai.autonomous.mechiduong`), a personal iPhone app that gives turn-by-turn directions for motorbike riders on a Huawei Watch GT 4.
>
> **Purpose**: While riding, the rider's hands stay on the handlebars and the phone is in a pocket or on a mount. The app computes a route and tracks the rider's position on the iPhone, then sends short navigation messages to a companion app on the watch so the rider can glance at the wrist: a turn arrow, the distance to the next turn, and a simplified route line.
>
> **Device manager (DEVICE_MANAGER)**: used only to check that a Huawei Watch is paired and connected, and to pick it as the target of the messages. We do not read or store any other device information.
>
> **Communications management (P2P)**: used only to send small navigation messages (under 1 KB each) from the iPhone app to our own watch app, and to ping the watch to open that app at the start of a trip. Messages go one way, phone to watch. They contain only a turn direction, a distance in meters, the turn instruction text, and a few simplified route points. No identifiers or account data are sent; only transient route geometry and maneuver text for the current trip.
>
> **Data handling**: nothing is uploaded to any server of ours. Messages go directly between the phone and the watch through Huawei Health. The user grants permission through the Huawei Health authorization screen before anything is sent, and can revoke it there at any time. The app is for the developer's own use and is not distributed publicly at this stage.

## Việc còn thiếu trong app (phải xong trước khi nộp hoặc trước khi spike)

- `ios/project.yml` hiện **chưa khai báo URL scheme** `mechiduong` (không có `CFBundleURLTypes`). Cần thêm trước khi Huawei Health quay về app sau bước cấp quyền, và nên có trước khi nộp vì đơn hỏi scheme "phải được định nghĩa trong app".
- Cần ảnh chụp màn hình luồng cấp quyền cho mục User authorization path; luồng này chỉ có khi đã nhúng WearEngineSDK, nên nếu chưa có thì nộp mô tả chữ trước và bổ sung ảnh khi Huawei yêu cầu.

## Nếu bị từ chối quyền P2P

Tài liệu Huawei ghi developer **cá nhân** chỉ chắc chắn xin được thông tin thiết bị cơ bản và quyền thông báo tin nhắn. Nếu Communications management bị từ chối hoặc chỉ cấp Device manager:

- **Dừng ở cách B** (thông báo iOS `timeSensitive` do Huawei Health chuyển sang đồng hồ). Theo thiết kế §4, B là sản phẩm cuối, không làm app đồng hồ JS.
- Không cần sửa gì ở app iPhone; chế độ "Thông báo" vẫn dùng bình thường.
- Muốn xin lại thì chuyển sang tài khoản doanh nghiệp, hoặc sửa mô tả mục đích rồi **Modify** và nộp lại.
