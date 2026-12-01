import Observation

/// Giữ mạnh các dịch vụ suốt vòng đời app (đặc biệt `NotifyLink`: `UNUserNotificationCenter.delegate` chỉ là tham chiếu yếu).
@MainActor @Observable
final class AppServices {
    let location = LocationService()
    let routes = MapKitRouteService()
    let notify = NotifyLink()
    let logger = TripLogger()

    /// Xin quyền vị trí lần đầu và bắt đầu nhận vị trí để tìm quanh người dùng.
    func start() {
        location.requestPermission()
        location.beginUpdates()
    }
}
