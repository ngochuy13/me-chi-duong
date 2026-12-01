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
}
