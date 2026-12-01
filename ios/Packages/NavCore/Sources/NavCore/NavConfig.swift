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
    /// Cách điểm cuối lộ trình chừng này (đường chim bay) cũng tính là đến nơi, dù đang lệch đường, mét:
    /// dừng trước đích, hoặc đích nằm trong ngõ ngoài lộ trình.
    public var arriveRadiusMeters = 50.0
    /// Chỉ xét đến nơi theo `arriveRadiusMeters` khi tiến độ trên lộ trình còn dưới chừng này, mét: lộ trình quay đầu
    /// có đích ngay sau lưng điểm xuất phát không được kết thúc ngay từ mẫu GPS đầu tiên.
    public var arriveRadiusZoneMeters = 150.0
    /// Còn cách đích (theo lộ trình) dưới chừng này thì không xin tính lại đường, mét.
    public var noRerouteNearEndMeters = 150.0
    /// Khoảng cách tối thiểu giữa hai lần xin tính lại đường, giây.
    public var rerouteMinInterval = 10.0
    /// Các mốc khoảng cách tới khúc rẽ để báo, mét.
    public var alertThresholds: [Double] = [300, 100, 30]
    /// Dưới tốc độ này (m/s) hướng di chuyển của GPS không đáng tin nên bỏ.
    public var minSpeedForCourse = 2.0

    public static let `default` = NavConfig()

    public init() {}
}
