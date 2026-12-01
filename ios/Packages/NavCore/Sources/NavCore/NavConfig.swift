import Foundation

/// Ngưỡng chạy của máy trạng thái dẫn đường.
public struct NavConfig: Sendable {
    /// Cách lộ trình quá chừng này thì tính là lệch đường, mét.
    public var offRouteMeters = 40.0
    /// Lệch liên tục chừng này mới kết luận lệch đường, giây.
    public var offRouteSeconds = 5.0
    /// Mẫu GPS sai số lớn hơn chừng này bị bỏ, mét.
    public var maxAccuracy = 50.0
    /// Còn cách đích chừng này thì tính là đã đến nơi, mét.
    public var arriveMeters = 25.0
    /// Khoảng cách tối thiểu giữa hai lần xin tính lại đường, giây.
    public var rerouteMinInterval = 10.0
    /// Các mốc khoảng cách tới khúc rẽ để báo, mét.
    public var alertThresholds: [Double] = [300, 100, 30]

    public static let `default` = NavConfig()

    public init() {}
}
