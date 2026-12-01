import CoreLocation
import MapKit

extension MKMapItem {
    /// Tên hiển thị của địa điểm (có thể thiếu với toạ độ trần).
    var displayName: String {
        name ?? "Điểm đến"
    }

    var coordinate: CLLocationCoordinate2D {
        if #available(iOS 26, *) {
            return location.coordinate
        }
        return placemark.coordinate
    }

    /// Địa chỉ một dòng; rỗng nếu không có.
    var addressLine: String {
        if #available(iOS 26, *) {
            return address?.fullAddress ?? ""
        }
        return placemark.title ?? ""
    }
}
