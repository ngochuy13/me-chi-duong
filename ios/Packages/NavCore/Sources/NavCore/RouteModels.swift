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

/// Một bước thô của nguồn tính đường (MapKit): polyline riêng, lời chỉ dẫn, độ dài.
public struct RawStep: Sendable {
    public var points: [Coordinate]
    public var instruction: String
    /// Độ dài bước, mét.
    public var distance: Double

    public init(points: [Coordinate], instruction: String, distance: Double) {
        self.points = points
        self.instruction = instruction
        self.distance = distance
    }
}

public struct RouteStep: Sendable {
    /// Chỉ số điểm trong `Route.points` nơi bước bắt đầu.
    public var startIndex: Int
    public var instruction: String
    /// Độ dài bước, mét.
    public var distance: Double
    public var maneuver: Maneuver
    /// Bước không báo khi tới gần: chỉ nói đích ở bên nào ("The destination is on your right"); lời này đã được
    /// chép sang bước đến nơi để thông báo đến nơi nói đúng bên.
    public var isSilent: Bool

    public init(startIndex: Int, instruction: String, distance: Double, maneuver: Maneuver, isSilent: Bool = false) {
        self.startIndex = startIndex
        self.instruction = instruction
        self.distance = distance
        self.maneuver = maneuver
        self.isSilent = isSilent
    }
}

public struct Route: Sendable {
    public var points: [Coordinate]
    public var steps: [RouteStep]
    /// Tổng chiều dài, mét.
    public var distance: Double
    public var expectedTime: TimeInterval
    /// Lộ trình có đoạn cao tốc (xe máy không được đi) dù đã xin né.
    public var hasHighways: Bool

    public init(
        points: [Coordinate], steps: [RouteStep], distance: Double, expectedTime: TimeInterval, hasHighways: Bool = false
    ) {
        self.points = points
        self.steps = steps
        self.distance = distance
        self.expectedTime = expectedTime
        self.hasHighways = hasHighways
    }
}
