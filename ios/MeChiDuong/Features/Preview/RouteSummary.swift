import Foundation
import NavCore

enum RouteSummary {
    private static let vietnamese = Locale(identifier: "vi_VN")

    /// "x,y km · z phút" (dấu phẩy thập phân kiểu Việt Nam).
    static func text(distance: Double, expectedTime: TimeInterval) -> String {
        let minutes = max(1, Int((expectedTime / 60).rounded()))
        return "\(kilometers(distance)) · \(minutes) phút"
    }

    /// "x,y km".
    static func kilometers(_ meters: Double) -> String {
        let value = (meters / 1000).formatted(.number.precision(.fractionLength(1)).locale(vietnamese))
        return "\(value) km"
    }

    /// Khoảng cách tới khúc rẽ: dưới 1 km làm tròn chục mét ("300 m"), từ 1 km đổi sang km.
    static func turnDistance(_ meters: Double) -> String {
        let rounded = roundedToTenMeters(meters)
        guard rounded < 1000 else { return kilometers(Double(rounded)) }
        return "\(rounded) m"
    }
}
