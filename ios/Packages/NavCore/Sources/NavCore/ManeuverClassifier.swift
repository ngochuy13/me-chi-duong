import Foundation

/// MapKit không trả loại rẽ nên mũi tên được suy từ góc rẽ hình học.
public enum ManeuverClassifier {
    /// Dưới ngưỡng này (|góc|, độ) coi là đi thẳng.
    static let straightLimit = 20.0
    /// Dưới ngưỡng này là chếch; từ đây trở lên là rẽ.
    static let slightLimit = 60.0
    /// Dưới ngưỡng này là rẽ; từ đây trở lên là rẽ gắt.
    static let turnLimit = 110.0
    /// Dưới ngưỡng này là rẽ gắt; từ đây trở lên là quay đầu.
    static let sharpLimit = 150.0
    /// Quãng (mét) đi dọc polyline để lấy hướng vào/ra, vì MapKit có điểm dày đặc.
    public static let defaultLookaround = 20.0

    /// Phân loại góc rẽ (độ, dương = phải, âm = trái).
    public static func classify(turnAngle: Double) -> Maneuver {
        let isRight = turnAngle >= 0
        switch abs(turnAngle) {
        case ..<straightLimit: return .straight
        case ..<slightLimit: return isRight ? .slightRight : .slightLeft
        case ..<turnLimit: return isRight ? .right : .left
        case ..<sharpLimit: return isRight ? .sharpRight : .sharpLeft
        default: return isRight ? .uTurnRight : .uTurnLeft
        }
    }

    /// Góc rẽ tại `index`: hướng ra trừ hướng vào, mỗi hướng đo tới điểm cách ~`lookaround` mét dọc polyline.
    /// Trả 0 khi `index` ngoài phạm vi hoặc là đầu/cuối tuyến (không có đoạn vào hoặc ra).
    public static func turnAngle(
        points: [Coordinate],
        at index: Int,
        lookaround: Double = defaultLookaround
    ) -> Double {
        guard index > 0, index < points.count - 1 else { return 0 }
        let before = points[reachIndex(in: points, from: index, direction: -1, lookaround: lookaround)]
        let after = points[reachIndex(in: points, from: index, direction: 1, lookaround: lookaround)]
        let incoming = bearing(before, points[index])
        let outgoing = bearing(points[index], after)
        return angleDelta(from: incoming, to: outgoing)
    }

    /// Đi từ `start` theo `direction` (+1/-1) tới điểm đầu tiên cách đủ `lookaround` mét dọc đường; hết đường thì dừng ở đầu mút.
    private static func reachIndex(in points: [Coordinate], from start: Int, direction: Int, lookaround: Double) -> Int {
        var current = start
        var travelled = 0.0
        while travelled < lookaround {
            let next = current + direction
            guard points.indices.contains(next) else { break }
            travelled += distance(points[current], points[next])
            current = next
        }
        return current
    }
}
