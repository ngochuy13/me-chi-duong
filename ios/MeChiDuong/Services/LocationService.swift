import CoreLocation
import NavCore
import Observation

/// Bọc `CLLocationManager` với hai chế độ:
/// - duyệt (mặc định): ~10 m, chỉ chạy khi app ở nền trước, không chỉ báo vị trí nền; cấp `freshFix` cho màn tìm/xem trước;
/// - dẫn đường (`start(onFix:)`): độ chính xác cao nhất, chạy được khi máy nằm trong túi.
@MainActor @Observable
final class LocationService: NSObject {
    /// Vị trí cũ hơn ngưỡng này (giây) không còn dùng làm điểm xuất phát/tâm tìm kiếm.
    nonisolated static let maxFixAge: TimeInterval = 120
    /// Chờ tối đa bao lâu cho một mẫu vị trí xin theo yêu cầu (`currentFix`).
    nonisolated static let requestTimeout: Duration = .seconds(10)

    private(set) var authorization: CLAuthorizationStatus
    @ObservationIgnored private var lastFix: Fix?
    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private let pending = PendingFix()
    @ObservationIgnored private var onFix: ((Fix) -> Void)?
    /// App đang ở nền trước (theo `resumeBrowsing`/`pauseBrowsing`), để biết hết chuyến thì có nhận vị trí tiếp không.
    @ObservationIgnored private var isForeground = false

    override init() {
        authorization = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.activityType = .automotiveNavigation
        manager.pausesLocationUpdatesAutomatically = false
        applyBrowseMode()
    }

    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    /// Vị trí gần nhất còn đủ mới, để màn tìm/xem trước biết xuất phát từ đâu; nil nếu chưa có hoặc đã cũ.
    func freshFix(maxAge: TimeInterval = LocationService.maxFixAge) -> Fix? {
        guard let lastFix, Date.now.timeIntervalSince(lastFix.timestamp) <= maxAge else { return nil }
        return lastFix
    }

    /// Vị trí mới đủ dùng: lấy `freshFix()` nếu có, không thì xin một mẫu (`requestLocation`) và chờ; nil nếu lỗi/hết giờ.
    func currentFix(timeout: Duration = LocationService.requestTimeout) async -> Fix? {
        if let fix = freshFix() { return fix }
        manager.requestLocation()
        return await pending.wait(timeout: timeout)
    }

    /// App lên nền trước: nhận vị trí ở chế độ duyệt (khởi động lại để có mẫu mới ngay cả khi máy đứng yên).
    func resumeBrowsing() {
        isForeground = true
        guard onFix == nil else { return }
        manager.stopUpdatingLocation()
        manager.startUpdatingLocation()
    }

    /// App xuống nền: ngừng nhận vị trí trừ khi đang dẫn đường.
    func pauseBrowsing() {
        isForeground = false
        guard onFix == nil else { return }
        manager.stopUpdatingLocation()
    }

    func start(onFix: @escaping (Fix) -> Void) {
        self.onFix = onFix
        applyNavigationMode()
        manager.startUpdatingLocation()
    }

    /// Hết dẫn đường: dừng hẳn cập nhật và tắt vị trí nền (kể cả khi chuyến kết thúc lúc app đang ở nền, không trông vào
    /// việc iOS treo app); app đang ở nền trước thì nhận lại vị trí ở chế độ duyệt cho `freshFix`.
    func stop() {
        onFix = nil
        manager.stopUpdatingLocation()
        applyBrowseMode()
        guard isForeground else { return }
        manager.startUpdatingLocation()
    }

    private func applyBrowseMode() {
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        manager.allowsBackgroundLocationUpdates = false
        manager.showsBackgroundLocationIndicator = false
    }

    private func applyNavigationMode() {
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
    }

    private func receive(_ locations: [CLLocation]) {
        let fixes = locations.compactMap(Self.makeFix)
        if let latest = fixes.last { lastFix = latest }
        fixes.forEach { onFix?($0) }
        pending.resolveAll(with: fixes.last)
    }

    /// Bỏ mẫu không hợp lệ (`horizontalAccuracy < 0`); hướng chỉ giữ khi hợp lệ và đang đủ nhanh.
    nonisolated static func makeFix(from location: CLLocation) -> Fix? {
        guard location.horizontalAccuracy >= 0 else { return nil }
        let hasCourse = location.course >= 0 && location.speed >= NavConfig.default.minSpeedForCourse
        return Fix(
            coordinate: Coordinate(location.coordinate),
            accuracy: location.horizontalAccuracy,
            timestamp: location.timestamp,
            course: hasCourse ? location.course : nil
        )
    }
}

extension LocationService: @preconcurrency CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorization = manager.authorizationStatus
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        receive(locations)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        pending.resolveAll(with: nil)
    }
}
