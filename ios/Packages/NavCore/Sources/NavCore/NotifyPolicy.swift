import Foundation

/// Một thông báo khúc rẽ cần phát lên điện thoại (và qua Huawei Health sang đồng hồ).
public struct Alert: Sendable, Equatable {
    public var stepIndex: Int
    /// Ngưỡng khoảng cách đã kích hoạt thông báo, mét; 0 cho thông báo đến nơi.
    public var threshold: Double
    public var title: String
    public var body: String

    public init(stepIndex: Int, threshold: Double, title: String, body: String) {
        self.stepIndex = stepIndex
        self.threshold = threshold
        self.title = title
        self.body = body
    }
}

public extension Maneuver {
    /// Ký hiệu một ký tự, theo thứ tự các `case`.
    var glyph: String {
        switch self {
        case .straight: "↑"
        case .slightLeft: "↖"
        case .left: "←"
        case .sharpLeft: "↙"
        case .uTurnLeft: "↶"
        case .slightRight: "↗"
        case .right: "→"
        case .sharpRight: "↘"
        case .uTurnRight: "↷"
        case .arrive: "⚑"
        }
    }
}

/// Quyết định khi nào bắn thông báo khúc rẽ: mỗi ngưỡng đúng một lần cho mỗi bước.
/// Một instance cho mỗi lộ trình; app tạo instance mới sau mỗi lần tính lại đường.
/// Instance "primed" (sau tính lại) im lặng đánh dấu đã bắn các ngưỡng đã vượt ở trạng thái đi đúng đường đầu tiên,
/// để lộ trình mới không báo lại ngưỡng xa cho khúc rẽ vừa được báo.
public struct NotifyPolicy: Sendable {
    private let thresholds: [Double]
    private var primed: Bool
    /// Ngưỡng nhỏ nhất đã bắn của từng bước; mọi ngưỡng lớn hơn coi như đã bắn.
    private var smallestFired: [Int: Double] = [:]
    private var arrivalFired = false

    public init(config: NavConfig = .default, primed: Bool = false) {
        thresholds = config.alertThresholds
        self.primed = primed
    }

    /// Trả về thông báo cần bắn cho trạng thái này, hoặc nil nếu không có gì mới.
    public mutating func evaluate(_ s: NavState) -> Alert? {
        switch s.phase {
        case .offRoute: return nil
        case .arrived: return arrivalAlert(s)
        case .navigating: return turnAlert(s)
        }
    }

    private mutating func arrivalAlert(_ s: NavState) -> Alert? {
        guard !arrivalFired else { return nil }
        arrivalFired = true
        return Alert(stepIndex: s.stepIndex, threshold: 0, title: "\(Maneuver.arrive.glyph) Đã đến nơi", body: "")
    }

    private mutating func turnAlert(_ s: NavState) -> Alert? {
        primeIfNeeded(s)
        let firedBelow = smallestFired[s.stepIndex] ?? .infinity
        let due = thresholds.filter { s.metersToManeuver <= $0 && $0 < firedBelow }.min()
        guard let threshold = due else { return nil }
        smallestFired[s.stepIndex] = threshold
        let distance = threshold == thresholds.min() ? "Ngay bây giờ" : "\(roundedToTen(s.metersToManeuver)) m"
        return Alert(
            stepIndex: s.stepIndex, threshold: threshold,
            title: "\(s.maneuver.glyph) \(distance)", body: s.instruction
        )
    }

    /// Trạng thái đi đúng đường đầu tiên của policy primed: mọi ngưỡng còn xa hơn khúc rẽ coi như đã bắn.
    /// Đã trong ngưỡng nhỏ nhất thì không đánh dấu gì, để "Ngay bây giờ" vẫn báo như thường.
    private mutating func primeIfNeeded(_ s: NavState) {
        guard primed else { return }
        primed = false
        guard let smallest = thresholds.min(), s.metersToManeuver > smallest else { return }
        smallestFired[s.stepIndex] = thresholds.filter { $0 >= s.metersToManeuver }.min()
    }

    private func roundedToTen(_ meters: Double) -> Int {
        Int((meters / 10).rounded()) * 10
    }
}
