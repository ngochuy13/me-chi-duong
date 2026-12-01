import SwiftUI

/// Giữ mạnh các dịch vụ suốt vòng đời app (đặc biệt `NotifyLink`: `UNUserNotificationCenter.delegate` chỉ là tham chiếu yếu).
/// Không `@Observable`: không có trạng thái nào để view theo dõi, các dịch vụ tự quan sát được nếu cần.
@MainActor
final class AppServices {
    let location = LocationService()
    let routes = MapKitRouteService()
    let notify = NotifyLink()
    let logger = TripLogger()

    /// Xin quyền vị trí lần đầu.
    func start() {
        location.requestPermission()
    }

    /// Chỉ nhận vị trí khi app ở nền trước (trừ lúc dẫn đường).
    func scenePhaseChanged(_ phase: ScenePhase) {
        switch phase {
        case .active: location.resumeBrowsing()
        case .background: location.pauseBrowsing()
        default: break
        }
    }
}
