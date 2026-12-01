import Foundation

enum RouteSummary {
    private static let vietnamese = Locale(identifier: "vi_VN")

    /// "x,y km · z phút" (dấu phẩy thập phân kiểu Việt Nam).
    static func text(distance: Double, expectedTime: TimeInterval) -> String {
        let kilometers = (distance / 1000).formatted(.number.precision(.fractionLength(1)).locale(vietnamese))
        let minutes = max(1, Int((expectedTime / 60).rounded()))
        return "\(kilometers) km · \(minutes) phút"
    }
}
