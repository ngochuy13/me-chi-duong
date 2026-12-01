import Foundation
import NavCore

/// Dữ liệu dựng sẵn dùng chung cho các test của NavCore.
enum Fixtures {
    static let origin = Coordinate(lat: 21.0, lon: 105.8)
    /// MapKit cho điểm dày đặc; fixture mô phỏng bằng 1 điểm mỗi 10 m.
    static let pointSpacing = 10.0

    private static let metersPerDegreeLat = 6_371_000 * Double.pi / 180

    /// Điểm cách `origin` `north` mét về phía Bắc và `east` mét về phía Đông.
    static func offset(north: Double, east: Double) -> Coordinate {
        let metersPerDegreeLon = metersPerDegreeLat * cos(origin.lat * Double.pi / 180)
        return Coordinate(
            lat: origin.lat + north / metersPerDegreeLat,
            lon: origin.lon + east / metersPerDegreeLon
        )
    }

    /// Đi Bắc 300 m, rẽ phải, đi Đông 200 m (tổng 500 m): bước đi thẳng, bước rẽ phải, bước đến nơi.
    static func lShapeRoute() -> Route {
        let northLegPoints = 300 / Int(pointSpacing)
        let eastLegPoints = 200 / Int(pointSpacing)
        let corner = northLegPoints
        let north = (0...northLegPoints).map { offset(north: Double($0) * pointSpacing, east: 0) }
        let east = (1...eastLegPoints).map { offset(north: 300, east: Double($0) * pointSpacing) }
        let points = north + east
        return Route(
            points: points,
            steps: [
                RouteStep(startIndex: 0, instruction: "Đi về hướng Bắc", distance: 300, maneuver: .straight),
                RouteStep(startIndex: corner, instruction: "Rẽ phải", distance: 200, maneuver: .right),
                RouteStep(startIndex: points.count - 1, instruction: "Đến nơi", distance: 0, maneuver: .arrive),
            ],
            distance: 500,
            expectedTime: 100
        )
    }

    /// Đi Bắc 300 m, quay đầu, đi Nam về đúng các điểm cũ (tổng 600 m): hai chiều chồng lên nhau.
    static func outAndBackRoute() -> Route {
        let legPoints = 300 / Int(pointSpacing)
        let out = (0...legPoints).map { offset(north: Double($0) * pointSpacing, east: 0) }
        let back = Array(out.dropLast().reversed())
        let points = out + back
        return Route(
            points: points,
            steps: [
                RouteStep(startIndex: 0, instruction: "Đi về hướng Bắc", distance: 300, maneuver: .straight),
                RouteStep(startIndex: legPoints, instruction: "Quay đầu", distance: 300, maneuver: .uTurnRight),
                RouteStep(startIndex: points.count - 1, instruction: "Đến nơi", distance: 0, maneuver: .arrive),
            ],
            distance: 600,
            expectedTime: 120
        )
    }

    /// Điểm nằm trên `route` cách đầu `along` mét (nội suy giữa hai điểm), dịch `east` mét sang Đông.
    static func offset(_ route: Route, along: Double, east: Double) -> Coordinate {
        var remaining = along
        for (a, b) in zip(route.points, route.points.dropFirst()) {
            let length = distance(a, b)
            if remaining <= length {
                let t = remaining / length
                let onRoute = Coordinate(lat: a.lat + (b.lat - a.lat) * t, lon: a.lon + (b.lon - a.lon) * t)
                return shifted(onRoute, east: east)
            }
            remaining -= length
        }
        return shifted(route.points[route.points.count - 1], east: east)
    }

    private static func shifted(_ c: Coordinate, east: Double) -> Coordinate {
        let metersPerDegreeLon = metersPerDegreeLat * cos(c.lat * Double.pi / 180)
        return Coordinate(lat: c.lat, lon: c.lon + east / metersPerDegreeLon)
    }
}

extension Fixtures {
    /// Mẫu GPS cách đầu `route` `along` mét, lệch `east` mét sang Đông, tại giây `t`.
    static func fix(
        along: Double,
        east: Double = 0,
        t: Double,
        accuracy: Double = 5,
        course: Double? = nil,
        route: Route = lShapeRoute()
    ) -> Fix {
        Fix(
            coordinate: offset(route, along: along, east: east),
            accuracy: accuracy,
            timestamp: Date(timeIntervalSince1970: t),
            course: course
        )
    }
}

extension Fixtures {
    /// Trạng thái đang đi đúng đường: ở bước `step`, còn `toTurn` mét tới khúc rẽ phải kế tiếp.
    static func state(step: Int, toTurn: Double) -> NavState {
        NavState(
            phase: .navigating, stepIndex: step, maneuver: .right, instruction: "Rẽ phải",
            metersToManeuver: toTurn, metersRemaining: toTurn + 500, shouldReroute: false
        )
    }
}
