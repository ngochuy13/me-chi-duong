import CoreLocation
import NavCore

/// Đổi qua lại giữa toạ độ của NavCore và của CoreLocation/MapKit.
extension Coordinate {
    init(_ coordinate: CLLocationCoordinate2D) {
        self.init(lat: coordinate.latitude, lon: coordinate.longitude)
    }
}

extension CLLocationCoordinate2D {
    init(_ coordinate: Coordinate) {
        self.init(latitude: coordinate.lat, longitude: coordinate.lon)
    }
}
