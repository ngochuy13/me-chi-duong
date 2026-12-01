import Foundation

/// Máy trạng thái dẫn đường: mỗi mẫu GPS vào, ra `NavState` (nil khi mẫu quá kém).
public struct NavigationEngine: Sendable {
    private var route: Route
    private var progress: RouteProgress
    private let config: NavConfig
    /// Vị trí bám gần nhất; lộ trình mới luôn bắt đầu ở chỗ người lái nên bám từ đầu tuyến, không tìm cả tuyến.
    private var snap = NavigationEngine.routeStart
    private var stepIndex = 0
    private var offRouteSince: Date?
    private var lastRerouteAt: Date?
    private var hasArrived = false

    private static let routeStart = Snap(segmentIndex: 0, distanceAlong: 0, crossTrack: 0)

    public init(route: Route, config: NavConfig = .default) {
        self.route = route
        self.progress = RouteProgress(route: route)
        self.config = config
    }

    public mutating func update(_ fix: Fix) -> NavState? {
        guard fix.accuracy <= config.maxAccuracy else { return nil }
        if hasArrived { return state(phase: .arrived, snap: snap, shouldReroute: false) }
        return advance(fix)
    }

    /// Đổi lộ trình mới: đặt lại bám, bước và bộ đếm lệch; giữ nhịp xin tính lại để không dội yêu cầu.
    public mutating func replaceRoute(_ route: Route) {
        self.route = route
        progress = RouteProgress(route: route)
        snap = Self.routeStart
        stepIndex = 0
        offRouteSince = nil
        hasArrived = false
    }

    private mutating func advance(_ fix: Fix) -> NavState {
        let current = resolveSnap(fix)
        snap = current
        stepIndex = max(stepIndex, step(at: current.distanceAlong))
        let onRoute = current.crossTrack <= config.offRouteMeters
        if hasReachedEnd(fix, snap: current, onRoute: onRoute) {
            hasArrived = true
            return state(phase: .arrived, snap: current, shouldReroute: false)
        }
        let phase = trackDeviation(onRoute: onRoute, at: fix.timestamp)
        let nearEnd = remaining(from: current) < config.noRerouteNearEndMeters
        let shouldReroute = phase == .offRoute && !nearEnd && claimRerouteSlot(at: fix.timestamp)
        return state(phase: phase, snap: current, shouldReroute: shouldReroute)
    }

    /// Đến nơi khi đi đúng đường tới sát cuối tuyến, hoặc khi đã vào quãng cuối và đứng trong bán kính quanh điểm cuối
    /// (dừng trước đích, đích trong ngõ) dù đang lệch đường.
    private func hasReachedEnd(_ fix: Fix, snap: Snap, onRoute: Bool) -> Bool {
        let left = remaining(from: snap)
        if onRoute, left <= config.arriveMeters { return true }
        guard left <= config.arriveRadiusZoneMeters, let end = route.points.last else { return false }
        return distance(fix.coordinate, end) <= config.arriveRadiusMeters
    }

    /// Bám theo hướng + vị trí trước; nếu lệch thì thử bỏ hướng (course trễ sau khúc cua gắt),
    /// rồi bỏ luôn vị trí trước (mất GPS lâu hơn cửa sổ) nhưng giữ hướng để không lẫn hai chiều trùng đường.
    /// Lấy kết quả đầu tiên còn trong ngưỡng.
    private func resolveSnap(_ fix: Fix) -> Snap {
        let first = progress.snap(fix.coordinate, heading: fix.course, after: snap)
        if first.crossTrack <= config.offRouteMeters { return first }
        let withoutHeading = progress.snap(fix.coordinate, after: snap)
        if withoutHeading.crossTrack <= config.offRouteMeters { return withoutHeading }
        let global = progress.snap(fix.coordinate, heading: fix.course, after: nil)
        return global.crossTrack <= config.offRouteMeters ? global : first
    }

    /// Bước cuối cùng đã đi qua điểm bắt đầu của nó.
    private func step(at distanceAlong: Double) -> Int {
        let passed = route.steps.lastIndex { position(of: $0) <= distanceAlong }
        return passed ?? 0
    }

    private func position(of step: RouteStep) -> Double {
        progress.cumulative[min(step.startIndex, progress.cumulative.count - 1)]
    }

    private func remaining(from snap: Snap) -> Double {
        max((progress.cumulative.last ?? 0) - snap.distanceAlong, 0)
    }

    private mutating func trackDeviation(onRoute: Bool, at time: Date) -> NavPhase {
        guard !onRoute else {
            offRouteSince = nil
            return .navigating
        }
        let since = offRouteSince ?? time
        offRouteSince = since
        return time.timeIntervalSince(since) >= config.offRouteSeconds ? .offRoute : .navigating
    }

    /// Cho phép xin tính lại nếu đã quá `rerouteMinInterval` kể từ lần trước; ghi nhận lần này.
    private mutating func claimRerouteSlot(at time: Date) -> Bool {
        if let last = lastRerouteAt, time.timeIntervalSince(last) < config.rerouteMinInterval { return false }
        lastRerouteAt = time
        return true
    }

    /// Đã đến nơi thì luôn hiện bước đến nơi (đến theo bán kính có thể còn đứng ở bước trước).
    private func state(phase: NavPhase, snap: Snap, shouldReroute: Bool) -> NavState {
        let remaining = remaining(from: snap)
        let upcoming = route.steps.indices.contains(stepIndex + 1) ? route.steps[stepIndex + 1] : nil
        let next = phase == .arrived ? nil : upcoming
        return NavState(
            phase: phase,
            stepIndex: stepIndex,
            maneuver: next?.maneuver ?? .arrive,
            instruction: (next ?? route.steps.last)?.instruction ?? "",
            metersToManeuver: next.map { max(position(of: $0) - snap.distanceAlong, 0) } ?? remaining,
            metersRemaining: remaining,
            shouldReroute: shouldReroute,
            isSilent: next?.isSilent ?? false
        )
    }
}
