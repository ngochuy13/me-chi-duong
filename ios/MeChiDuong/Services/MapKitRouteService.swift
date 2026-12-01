import CoreLocation
import MapKit
import NavCore

enum RouteError: Error, LocalizedError {
    case noRoute
    case network
    case noLocation

    var errorDescription: String? {
        switch self {
        case .noRoute: "Không tìm được đường đi tới nơi này."
        case .network: "Không tính được đường. Kiểm tra kết nối mạng rồi thử lại."
        case .noLocation: "Chưa xác định được vị trí của bạn. Bật định vị rồi thử lại."
        }
    }
}

/// Tính đường bằng MapKit: xe máy đi như ô tô nhưng tránh đường cao tốc. Không cần key.
struct MapKitRouteService: RouteService {
    func route(from: Coordinate, to: Coordinate) async throws -> Route {
        try await route(from: from, to: Self.mapItem(at: to))
    }

    /// Dùng ở màn xem trước, nơi đích là kết quả tìm kiếm sẵn dạng `MKMapItem`.
    /// `@MainActor` vì `MKMapItem` không `Sendable` nên không được vượt biên actor.
    @MainActor
    func route(from: Coordinate, to destination: MKMapItem) async throws -> Route {
        let request = MKDirections.Request()
        request.source = Self.mapItem(at: from)
        request.destination = destination
        request.transportType = .automobile
        request.highwayPreference = .avoid
        request.requestsAlternateRoutes = false
        let mkRoute = try await Self.calculate(request)
        return RouteAssembler.assemble(
            steps: Self.rawSteps(of: mkRoute), expectedTime: mkRoute.expectedTravelTime, hasHighways: mkRoute.hasHighways
        )
    }

    @MainActor
    private static func calculate(_ request: MKDirections.Request) async throws -> MKRoute {
        do {
            let response = try await MKDirections(request: request).calculate()
            guard let route = response.routes.first else { throw RouteError.noRoute }
            return route
        } catch let error as RouteError {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as MKError where error.code == .directionsNotFound {
            throw RouteError.noRoute
        } catch {
            throw RouteError.network
        }
    }

    private static func rawSteps(of route: MKRoute) -> [RawStep] {
        route.steps.map { RawStep(points: coordinates(of: $0.polyline), instruction: $0.instructions, distance: $0.distance) }
    }

    private static func coordinates(of polyline: MKPolyline) -> [Coordinate] {
        var buffer = [CLLocationCoordinate2D](repeating: kCLLocationCoordinate2DInvalid, count: polyline.pointCount)
        polyline.getCoordinates(&buffer, range: NSRange(location: 0, length: polyline.pointCount))
        return buffer.map { Coordinate(lat: $0.latitude, lon: $0.longitude) }
    }

    private static func mapItem(at coordinate: Coordinate) -> MKMapItem {
        let location = CLLocationCoordinate2D(latitude: coordinate.lat, longitude: coordinate.lon)
        return MKMapItem(placemark: MKPlacemark(coordinate: location))
    }
}
