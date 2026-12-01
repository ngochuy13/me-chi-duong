import Foundation

/// Vị trí GPS đã bám lên lộ trình.
public struct Snap: Sendable, Equatable {
    /// Chỉ số đoạn (điểm `segmentIndex` -> `segmentIndex + 1`) chứa vị trí bám.
    public var segmentIndex: Int
    /// Quãng đường từ đầu lộ trình tới vị trí bám, mét.
    public var distanceAlong: Double
    /// Khoảng cách vuông góc từ GPS tới lộ trình, mét.
    public var crossTrack: Double

    public init(segmentIndex: Int, distanceAlong: Double, crossTrack: Double) {
        self.segmentIndex = segmentIndex
        self.distanceAlong = distanceAlong
        self.crossTrack = crossTrack
    }
}

/// Bám toạ độ GPS lên đường gấp khúc của lộ trình.
public struct RouteProgress: Sendable {
    /// Bề rộng cửa sổ tìm phía trước vị trí bám trước đó, mét.
    public static let defaultWindow: Double = 150
    /// Cho phép lùi tối đa chừng này so với vị trí bám trước đó (nhiễu GPS), mét.
    public static let backwardTolerance: Double = 20

    /// Hai ứng viên có crossTrack chênh nhau không quá chừng này (nhiễu số học) coi là hoà, mét.
    public static let tieTolerance: Double = 0.5

    /// Độ lệch hướng tối đa giữa `heading` và hướng đoạn đường để đoạn còn được xét, độ.
    public static let maxHeadingDelta: Double = 90

    private let points: [Coordinate]
    /// Quãng đường cộng dồn tại từng điểm; `cumulative[0] == 0`.
    public let cumulative: [Double]

    public init(route: Route) {
        points = route.points
        var total = 0.0
        cumulative = route.points.indices.map { i in
            if i > 0 { total += distance(route.points[i - 1], route.points[i]) }
            return total
        }
    }

    /// Có `previous`: chỉ xét các đoạn trong `[previous - backwardTolerance, previous + window]`.
    /// Có `heading` (độ, 0 = Bắc, chiều kim đồng hồ): loại các đoạn lệch hướng quá `maxHeadingDelta`
    /// (trừ khi loại hết) để hai chiều trùng đường không bị lẫn. Không có `previous`: xét cả lộ trình.
    public func snap(
        _ c: Coordinate,
        heading: Double? = nil,
        after previous: Snap?,
        window: Double = RouteProgress.defaultWindow
    ) -> Snap {
        guard points.count >= 2 else {
            return Snap(segmentIndex: 0, distanceAlong: 0, crossTrack: points.first.map { distance(c, $0) } ?? 0)
        }
        let segments = Array(candidateSegments(after: previous, window: window))
        let snaps = alignedSegments(segments, heading: heading).map { snapToSegment(c, index: $0) }
        let nearest = snaps.map(\.crossTrack).min() ?? 0
        let ties = snaps.filter { $0.crossTrack <= nearest + Self.tieTolerance }
        return preferred(among: ties, after: previous)
    }

    /// Giữ các đoạn cùng chiều `heading` (đoạn dài 0 không có hướng nên luôn giữ); rỗng thì giữ tất cả.
    private func alignedSegments(_ segments: [Int], heading: Double?) -> [Int] {
        guard let heading else { return segments }
        let aligned = segments.filter { index in
            guard cumulative[index + 1] > cumulative[index] else { return true }
            let segmentBearing = bearing(points[index], points[index + 1])
            return abs(angleDelta(from: heading, to: segmentBearing)) <= Self.maxHeadingDelta
        }
        return aligned.isEmpty ? segments : aligned
    }

    /// `ties` đã sắp theo `distanceAlong` tăng dần. Không có `previous`: lấy đoạn đầu tiên.
    /// Có `previous`: lấy ứng viên gần nó nhất theo quãng đường; hoà đúng thì ưu tiên phía trước.
    private func preferred(among ties: [Snap], after previous: Snap?) -> Snap {
        guard let previous else { return ties[0] }
        func gap(_ snap: Snap) -> Double { abs(snap.distanceAlong - previous.distanceAlong) }
        return ties.dropFirst().reduce(ties[0]) { best, snap in
            let isCloser = gap(snap) < gap(best)
            let isForwardTie = gap(snap) == gap(best) && snap.distanceAlong > best.distanceAlong
            return isCloser || isForwardTie ? snap : best
        }
    }

    private func candidateSegments(after previous: Snap?, window: Double) -> ClosedRange<Int> {
        let lastSegment = points.count - 2
        guard let previous else { return 0...lastSegment }
        let low = previous.distanceAlong - Self.backwardTolerance
        let high = previous.distanceAlong + window
        let first = min(max(firstIndex(where: { $0 >= low }) - 1, 0), lastSegment)
        let last = min(max(firstIndex(where: { $0 > high }) - 1, first), lastSegment)
        return first...last
    }

    /// Chỉ số đầu tiên trong `cumulative` thoả `predicate` (đơn điệu); `count` nếu không có.
    private func firstIndex(where predicate: (Double) -> Bool) -> Int {
        var low = 0
        var high = cumulative.count
        while low < high {
            let mid = (low + high) / 2
            if predicate(cumulative[mid]) { high = mid } else { low = mid + 1 }
        }
        return low
    }

    private func snapToSegment(_ c: Coordinate, index: Int) -> Snap {
        let a = project(points[index], origin: c)
        let b = project(points[index + 1], origin: c)
        let dx = b.x - a.x
        let dy = b.y - a.y
        let lengthSquared = dx * dx + dy * dy
        let t = lengthSquared == 0 ? 0 : min(max(-(a.x * dx + a.y * dy) / lengthSquared, 0), 1)
        let crossTrack = hypot(a.x + t * dx, a.y + t * dy)
        let along = cumulative[index] + t * (cumulative[index + 1] - cumulative[index])
        return Snap(segmentIndex: index, distanceAlong: along, crossTrack: crossTrack)
    }
}
