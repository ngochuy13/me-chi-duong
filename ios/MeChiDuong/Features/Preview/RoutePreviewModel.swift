import CoreLocation
import MapKit
import NavCore
import Observation

@MainActor @Observable
final class RoutePreviewModel {
    enum State {
        case loading
        case ready(Route)
        case failed(String)
    }

    let destination: MKMapItem
    private(set) var state: State = .loading

    @ObservationIgnored private let routes: MapKitRouteService
    @ObservationIgnored private let location: LocationService

    init(destination: MKMapItem, routes: MapKitRouteService, location: LocationService) {
        self.destination = destination
        self.routes = routes
        self.location = location
    }

    func load() async {
        state = .loading
        let fix = await location.currentFix()
        guard !Task.isCancelled else { return }
        guard let origin = fix?.coordinate else { return fail(RouteError.noLocation) }
        do {
            state = .ready(try await routes.route(from: origin, to: destination))
        } catch is CancellationError {
            return
        } catch {
            fail(error)
        }
    }

    var route: Route? {
        guard case .ready(let route) = state else { return nil }
        return route
    }

    private func fail(_ error: Error) {
        state = .failed(error.localizedDescription)
    }
}

extension Route {
    var coordinates: [CLLocationCoordinate2D] {
        points.map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lon) }
    }

    /// Khung bản đồ ôm trọn lộ trình, chừa lề để không dính mép.
    var boundingRect: MKMapRect {
        let rect = MKPolyline(coordinates: coordinates, count: points.count).boundingMapRect
        return rect.insetBy(dx: -rect.width * 0.25, dy: -rect.height * 0.25)
    }
}
