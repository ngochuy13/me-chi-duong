import NavCore
import UserNotifications

/// Đẩy khúc rẽ ra thông báo cục bộ; Huawei Health chuyển tiếp thông báo này sang đồng hồ.
@MainActor
final class NotifyLink: NSObject, UNUserNotificationCenterDelegate {
    /// Id cố định: thông báo mới thay thông báo cũ, không chồng chất trên đồng hồ.
    static let requestID = "nav"

    private let center = UNUserNotificationCenter.current()

    override init() {
        super.init()
        center.delegate = self
    }

    func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func post(_ alert: Alert) {
        let content = UNMutableNotificationContent()
        content.title = alert.title
        content.body = alert.body
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        let request = UNNotificationRequest(identifier: Self.requestID, content: content, trigger: nil)
        let center = center
        Task { try? await center.add(request) }
    }

    /// Vẫn hiện banner khi app đang mở (mặc định iOS sẽ nuốt thông báo).
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
