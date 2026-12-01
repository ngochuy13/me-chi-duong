import Foundation

/// Nguồn tính lộ trình (MapKit ở app, giả lập ở test).
public protocol RouteService: Sendable {
    func route(from: Coordinate, to: Coordinate) async throws -> Route
}
