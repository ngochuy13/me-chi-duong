# me-chi-duong

Chỉ đường xe máy từ **iPhone** lên **Huawei Watch GT 4**: mũi tên, số mét tới khúc rẽ và nét vẽ lộ trình trên cổ tay.

- `ios/` — app iPhone (Swift/SwiftUI): tìm điểm đến, tính đường bằng Apple Maps (né cao tốc), bám GPS, gửi chỉ dẫn xuống đồng hồ qua Huawei Wear Engine, hoặc bắn thông báo.
- `watch/` — app đồng hồ (JS lite wearable, DevEco Studio).
- `docs/` — thiết kế, kế hoạch.

Thiết kế: [docs/superpowers/specs/2026-12-01-me-chi-duong-design.md](docs/superpowers/specs/2026-12-01-me-chi-duong-design.md)

## Cài lần đầu

1. Cài [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`), rồi:
   ```bash
   cd ios && xcodegen generate
   open MeChiDuong.xcodeproj
   ```
   File `.xcodeproj` được sinh ra, không commit.
2. Trong Xcode chọn target **MeChiDuong**, ký bằng team `54DJVWMJCC` (bundle id `ai.autonomous.mechiduong`), cắm iPhone và bấm Run. Lần đầu cho phép vị trí.
3. Ra chỗ có GPS, mở app, tìm một điểm đến gần, bấm **Đi** để bắt đầu một chuyến. Lúc này app mới xin quyền thông báo (bấm **Cho phép**); khi có vị trí, app bắn thông báo đầu tiên ("Xuất phát"). Thấy thông báo đó rồi bấm **Dừng** là xong.
4. Chỉ sau bước 3 mới có mục **Cài đặt → Thông báo → Mẹ Chỉ Đường** trên iPhone: bật **Cho phép thông báo** và **Nhạy cảm thời gian** (entitlement time-sensitive đã có trong app).
5. Cũng chỉ sau khi app đã bắn một thông báo, "Mẹ Chỉ Đường" mới hiện trong danh sách thông báo của Huawei Health: **Huawei Health → Thiết bị → Thông báo → bật "Mẹ Chỉ Đường"** (tên mục có thể khác). Không bật thì thông báo không tới đồng hồ.

Lưu ý khi dùng:

- Chỉ dẫn của MapKit theo ngôn ngữ hệ thống: iPhone để tiếng Anh thì câu chỉ đường là tiếng Anh. Đổi iPhone sang tiếng Việt để có chỉ dẫn tiếng Việt.
- Giữ điện thoại mở khoá với app đang hiện, hoặc khoá màn hình để app dẫn đường chạy nền (đã bật background location).
- Thông báo chỉ tới đồng hồ khi Huawei Health được phép chuyển tiếp thông báo của app này (bước 5).
- Màn xem trước báo "Lộ trình có đoạn cao tốc — xe máy không được đi" khi Apple Maps vẫn cho đi cao tốc dù đã xin né: đổi điểm đến hoặc tự tránh đoạn đó.

Cách A (app đồng hồ qua Wear Engine) cần Huawei duyệt quyền trước: xem [docs/wear-engine-don-xin.md](docs/wear-engine-don-xin.md).

### Chạy thử trên simulator

```bash
xcrun simctl list devices booted            # lấy udid
ios/scripts/sim-route.sh <udid> [tốc độ m/s]  # phát lại thu-ha-noi.gpx (Đồng Xuân → Nhà hát lớn)
python3 -I ios/scripts/gpx-from-log.py <trip.jsonl> [out.gpx]  # tạo GPX từ dòng route: đầu tiên của log chuyến đi
cd ios/Packages/NavCore && swift test       # test logic dẫn đường trên Mac
```

### Kiểm tra khi chạy thử đường

Chạy một chuyến thật, lấy log chuyến đi (mục dưới), rồi soát:

- [ ] Thông báo thứ 2 và thứ 3 của cùng một khúc rẽ (100 m, "Ngay bây giờ") có làm GT 4 rung, không chỉ thông báo đầu.
- [ ] Đếm số lần tính lại đường trong log (dòng `tính lại đường từ …`); nhiều bất thường thì gửi log để chỉnh ngưỡng.
- [ ] Màn xem trước không hiện cảnh báo cao tốc trên các tuyến quen (Vành đai 3 trên cao, Đại lộ Thăng Long phải bị né; nếu cảnh báo hiện thì MapKit đang cho đi cao tốc).
- [ ] Ghi % pin iPhone (và đồng hồ) trước và sau chuyến.
- [ ] Khoá máy để trong túi khoảng một tiếng: app vẫn dẫn đường (log còn dòng `fix` đều đặn, thông báo vẫn tới).
- [ ] Đọc các dòng `bước i:` ở đầu log: lời tiếng Việt của MapKit cho "giữ/chếch", "đích/điểm đến" và "quay đầu" phải khớp danh sách từ khoá trong `InstructionSide.swift` (mã mũi tên đúng bên, bước đích ghi `(im lặng)`).

### Lấy log chuyến đi

Mỗi chuyến ghi một file `.jsonl` vào `Documents/trips/` của app. Cách dễ nhất: cuối chuyến bấm **Chia sẻ log chuyến đi** trong app (AirDrop, Lưu vào Tệp). Cách khác: Xcode → Window → Devices and Simulators → chọn iPhone → app → **Download Container**, rồi mở `AppData/Documents/trips/`. Info.plist chưa bật `UIFileSharingEnabled` nên Finder → iPhone → Files không thấy app này.
