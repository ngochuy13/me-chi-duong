import Foundation

public struct Coordinate: Sendable, Equatable {
    public var lat: Double
    public var lon: Double

    public init(lat: Double, lon: Double) {
        self.lat = lat
        self.lon = lon
    }
}

/// Điểm phẳng cục bộ tính bằng mét: x = Đông, y = Bắc.
public struct LocalPoint: Sendable, Equatable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

private let earthRadius: Double = 6_371_000
private let degreesPerRadian = 180 / Double.pi

private func radians(_ degrees: Double) -> Double { degrees / degreesPerRadian }

/// Khoảng cách đường tròn lớn (haversine), đơn vị mét.
public func distance(_ a: Coordinate, _ b: Coordinate) -> Double {
    let dLat = radians(b.lat - a.lat)
    let dLon = radians(b.lon - a.lon)
    let h = sin(dLat / 2) * sin(dLat / 2)
        + cos(radians(a.lat)) * cos(radians(b.lat)) * sin(dLon / 2) * sin(dLon / 2)
    return 2 * earthRadius * atan2(h.squareRoot(), (1 - h).squareRoot())
}

/// Hướng từ `a` tới `b` theo độ, [0, 360), 0 = Bắc, thuận chiều kim đồng hồ.
public func bearing(_ a: Coordinate, _ b: Coordinate) -> Double {
    let lat1 = radians(a.lat)
    let lat2 = radians(b.lat)
    let dLon = radians(b.lon - a.lon)
    let y = sin(dLon) * cos(lat2)
    let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
    let degrees = atan2(y, x) * degreesPerRadian
    let normalized = degrees.truncatingRemainder(dividingBy: 360)
    return normalized < 0 ? normalized + 360 : normalized
}

/// Chênh lệch hướng `to - from` chuẩn hoá về (-180, 180]; dương = rẽ phải.
public func angleDelta(from: Double, to: Double) -> Double {
    var delta = (to - from).truncatingRemainder(dividingBy: 360)
    if delta > 180 { delta -= 360 }
    if delta <= -180 { delta += 360 }
    return delta
}

/// Làm tròn tới chục mét gần nhất, để số trên thông báo và trên màn hình khớp nhau.
public func roundedToTenMeters(_ meters: Double) -> Int {
    Int((meters / 10).rounded()) * 10
}

/// Chiếu equirectangular quanh `origin`, đơn vị mét.
public func project(_ c: Coordinate, origin: Coordinate) -> LocalPoint {
    let x = radians(c.lon - origin.lon) * earthRadius * cos(radians(origin.lat))
    let y = radians(c.lat - origin.lat) * earthRadius
    return LocalPoint(x: x, y: y)
}
