import NavCore
import UserNotifications

/// Đẩy khúc rẽ ra thông báo cục bộ; Huawei Health chuyển tiếp thông báo này sang đồng hồ.
@MainActor
final class NotifyLink: NSObject, UNUserNotificationCenterDelegate {
    /// Id cố định: thông báo mới thay thông báo cũ, không chồng chất trên đồng hồ.
    private static let requestID = "nav"

    private let center = UNUserNotificationCenter.current()

    override init() {
        super.init()
        center.delegate = self
    }

    func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Ném lỗi khi iOS từ chối (chưa cấp quyền, hệ thống lỗi) để người gọi ghi vào log chuyến đi.
    /// Gỡ thông báo cũ cùng id trước: thay tại chỗ thì ANCS báo "Modified" và đồng hồ có thể không rung; gỡ rồi thêm
    /// thì mỗi khúc rẽ là một "Added" mới.
    func post(_ alert: Alert) async throws {
        center.removeDeliveredNotifications(withIdentifiers: [Self.requestID])
        center.removePendingNotificationRequests(withIdentifiers: [Self.requestID])
        let content = UNMutableNotificationContent()
        content.title = alert.title
        content.body = alert.body
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        let request = UNNotificationRequest(identifier: Self.requestID, content: content, trigger: nil)
        try await center.add(request)
    }

    /// Vẫn hiện banner khi app đang mở (mặc định iOS sẽ nuốt thông báo).
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
