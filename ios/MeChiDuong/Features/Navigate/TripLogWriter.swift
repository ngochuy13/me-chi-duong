import Foundation
import NavCore

/// Đưa sự kiện vào `TripLogger` đúng thứ tự gọi: mỗi `Task` rời nhau thì actor không đảm bảo FIFO,
/// nên mọi dòng đi qua một hàng đợi và một tác vụ duy nhất.
@MainActor
final class TripLogWriter {
    private let continuation: AsyncStream<String>.Continuation
    private let drain: Task<Void, Never>
    private let logger: TripLogger

    init(logger: TripLogger, destination: String) {
        let (stream, continuation) = AsyncStream.makeStream(of: String.self)
        self.logger = logger
        self.continuation = continuation
        drain = Task {
            await logger.start(destination: destination)
            for await event in stream { await logger.log(event) }
        }
    }

    func log(_ event: String) {
        continuation.yield(event)
    }

    /// Chờ ghi nốt các dòng còn đợi rồi đóng file; trả đường dẫn để chia sẻ.
    func close() async -> URL? {
        continuation.finish()
        await drain.value
        return await logger.finish()
    }
}

/// Định dạng các dòng log chuyến đi.
enum TripLogLine {
    static func fix(_ fix: Fix, state: NavState?) -> String {
        let position = "\(fix.coordinate.lat),\(fix.coordinate.lon) ±\(Int(fix.accuracy)) m"
        guard let state else { return "fix \(position) bỏ qua (kém chính xác)" }
        let toTurn = Int(state.metersToManeuver)
        return "fix \(position) \(state.phase) bước \(state.stepIndex) còn \(toTurn) m tới \(state.maneuver.rawValue)"
    }

    static func alert(_ alert: Alert) -> String {
        "alert bước \(alert.stepIndex) ngưỡng \(Int(alert.threshold)) m: \(alert.title) \(alert.body)"
    }
}
