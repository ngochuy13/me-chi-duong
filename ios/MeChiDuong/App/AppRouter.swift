import MapKit
import NavCore
import Observation

@MainActor @Observable
final class AppRouter {
    enum Screen {
        case search
        /// Xem trước tới đích; lộ trình do chính màn xem trước tính (và tính lại khi lỗi).
        case preview(MKMapItem)
        case navigate(MKMapItem, Route)
    }

    var screen: Screen = .search
}
