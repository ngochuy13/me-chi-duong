import Foundation
import NavCore

/// Đưa sự kiện vào `TripLogger` đúng thứ tự gọi (actor không đảm bảo FIFO giữa các `Task` rời nhau).
@MainActor
final class TripLogWriter {
    private let queue = SerialTaskQueue()
    private let logger: TripLogger

    init(logger: TripLogger, destination: String) {
        self.logger = logger
        queue.enqueue { await logger.start(destination: destination) }
    }

    func log(_ event: String) {
        queue.enqueue { [logger] in await logger.log(event) }
    }

    /// Chờ ghi nốt các dòng còn đợi rồi đóng file; trả đường dẫn để chia sẻ.
    func close() async -> URL? {
        await queue.finish()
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

    /// Dòng `route:` (đa tuyến `lat,lon;lat,lon;…`, 6 số lẻ — `gpx-from-log.py` đọc dòng này) rồi mỗi bước một dòng
    /// (`bước i: MÃ lời chỉ dẫn`, bước im lặng ghi thêm `(im lặng)`) để soi mũi tên sai khi chạy thật.
    static func route(_ route: Route) -> [String] {
        let polyline = route.points.map { String(format: "%.6f,%.6f", $0.lat, $0.lon) }.joined(separator: ";")
        let steps = route.steps.enumerated().map { index, step in
            "bước \(index): \(step.maneuver.rawValue)\(step.isSilent ? " (im lặng)" : "") \(step.instruction)"
        }
        let highway = route.hasHighways ? [highwayLine] : []
        return ["\(routePrefix)\(polyline)"] + highway + steps
    }

    static let routePrefix = "route: "

    /// Ghi kèm lộ trình (lúc bắt đầu và mỗi lần tính lại) khi MapKit vẫn cho đi cao tốc dù đã xin né.
    static let highwayLine = "cao tốc: có"

    static func alert(_ alert: Alert) -> String {
        "alert bước \(alert.stepIndex) ngưỡng \(Int(alert.threshold)) m: \(alert.title) \(alert.body)"
    }
}
