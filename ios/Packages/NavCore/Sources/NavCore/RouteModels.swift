import Foundation

/// Mã mũi tên rẽ; rawValue là mã gửi sang đồng hồ.
public enum Maneuver: String, Sendable {
    case straight = "S"
    case slightLeft = "SL"
    case left = "L"
    case sharpLeft = "HL"
    case uTurnLeft = "UL"
    case slightRight = "SR"
    case right = "R"
    case sharpRight = "HR"
    case uTurnRight = "UR"
    case arrive = "END"
}

public struct RouteStep: Sendable {
    /// Chỉ số điểm trong `Route.points` nơi bước bắt đầu.
    public var startIndex: Int
    public var instruction: String
    /// Độ dài bước, mét.
    public var distance: Double
    public var maneuver: Maneuver

    public init(startIndex: Int, instruction: String, distance: Double, maneuver: Maneuver) {
        self.startIndex = startIndex
        self.instruction = instruction
        self.distance = distance
        self.maneuver = maneuver
    }
}

public struct Route: Sendable {
    public var points: [Coordinate]
    public var steps: [RouteStep]
    /// Tổng chiều dài, mét.
    public var distance: Double
    public var expectedTime: TimeInterval

    public init(points: [Coordinate], steps: [RouteStep], distance: Double, expectedTime: TimeInterval) {
        self.points = points
        self.steps = steps
        self.distance = distance
        self.expectedTime = expectedTime
    }
}
