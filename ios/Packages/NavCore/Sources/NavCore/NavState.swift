import Foundation

/// Một mẫu GPS.
public struct Fix: Sendable {
    public var coordinate: Coordinate
    /// Sai số ngang, mét.
    public var accuracy: Double
    public var timestamp: Date
    /// Hướng di chuyển theo GPS, độ (0 = Bắc); nil khi chưa biết.
    public var course: Double?

    public init(coordinate: Coordinate, accuracy: Double, timestamp: Date, course: Double? = nil) {
        self.coordinate = coordinate
        self.accuracy = accuracy
        self.timestamp = timestamp
        self.course = course
    }
}

public enum NavPhase: Sendable, Equatable {
    case navigating, offRoute, arrived
}

public struct NavState: Sendable, Equatable {
    public var phase: NavPhase
    public var stepIndex: Int
    /// Khúc rẽ kế tiếp (bước `stepIndex + 1`), hoặc `.arrive` ở bước cuối.
    public var maneuver: Maneuver
    public var instruction: String
    public var metersToManeuver: Double
    public var metersRemaining: Double
    public var shouldReroute: Bool
    /// Khúc kế tiếp là bước im lặng (`RouteStep.isSilent`): hiện trên màn nhưng không thông báo.
    public var isSilent: Bool

    public init(
        phase: NavPhase, stepIndex: Int, maneuver: Maneuver, instruction: String,
        metersToManeuver: Double, metersRemaining: Double, shouldReroute: Bool, isSilent: Bool = false
    ) {
        self.phase = phase
        self.stepIndex = stepIndex
        self.maneuver = maneuver
        self.instruction = instruction
        self.metersToManeuver = metersToManeuver
        self.metersRemaining = metersRemaining
        self.shouldReroute = shouldReroute
        self.isSilent = isSilent
    }
}
