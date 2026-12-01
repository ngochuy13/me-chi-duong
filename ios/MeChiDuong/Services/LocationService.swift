import CoreLocation
import NavCore
import Observation

/// Bọc `CLLocationManager`: phát `Fix` hợp lệ cho engine dẫn đường, chạy được khi máy nằm trong túi.
@MainActor @Observable
final class LocationService: NSObject {
    /// Dưới tốc độ này (m/s) hướng GPS không đáng tin nên bỏ.
    nonisolated static let minSpeedForCourse = 2.0

    private(set) var authorization: CLAuthorizationStatus
    /// Vị trí mới nhất, để màn tìm/xem trước biết xuất phát từ đâu và tìm quanh đâu.
    private(set) var lastFix: Fix?
    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private var onFix: ((Fix) -> Void)?

    override init() {
        authorization = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.activityType = .automotiveNavigation
        manager.allowsBackgroundLocationUpdates = true
        manager.pausesLocationUpdatesAutomatically = false
        manager.showsBackgroundLocationIndicator = true
    }

    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    /// Bắt đầu nhận vị trí (cập nhật `lastFix`) mà chưa cần engine dẫn đường.
    func beginUpdates() {
        manager.startUpdatingLocation()
    }

    func start(onFix: @escaping (Fix) -> Void) {
        self.onFix = onFix
        manager.startUpdatingLocation()
    }

    func stop() {
        manager.stopUpdatingLocation()
        onFix = nil
    }

    private func receive(_ locations: [CLLocation]) {
        let fixes = locations.compactMap(Self.makeFix)
        if let latest = fixes.last { lastFix = latest }
        fixes.forEach { onFix?($0) }
    }

    /// Bỏ mẫu không hợp lệ (`horizontalAccuracy < 0`); hướng chỉ giữ khi hợp lệ và đang đủ nhanh.
    nonisolated static func makeFix(from location: CLLocation) -> Fix? {
        guard location.horizontalAccuracy >= 0 else { return nil }
        let hasCourse = location.course >= 0 && location.speed >= minSpeedForCourse
        return Fix(
            coordinate: Coordinate(lat: location.coordinate.latitude, lon: location.coordinate.longitude),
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
}
