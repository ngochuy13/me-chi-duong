import NavCore

/// Phát thông báo khúc rẽ đúng thứ tự đã quyết định: ghi log ngay lúc quyết định, gửi lần lượt qua một hàng đợi
/// để thông báo cũ ("100 m") không bao giờ tới sau và đè thông báo mới ("Ngay bây giờ").
@MainActor
final class AlertDelivery {
    private let queue = SerialTaskQueue()
    private let notify: NotifyLink
    private let log: TripLogWriter

    init(notify: NotifyLink, log: TripLogWriter) {
        self.notify = notify
        self.log = log
    }

    func send(_ alert: Alert) {
        log.log(TripLogLine.alert(alert))
        queue.enqueue { [notify, log] in
            do {
                try await notify.post(alert)
            } catch {
                log.log("thông báo lỗi: \(error.localizedDescription)")
            }
        }
    }

    /// Gửi nốt các thông báo đang chờ rồi đóng hàng đợi.
    func finish() async {
        await queue.finish()
    }
}
