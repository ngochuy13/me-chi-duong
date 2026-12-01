import Foundation

/// Máy trạng thái dẫn đường: mỗi mẫu GPS vào, ra `NavState` (nil khi mẫu quá kém).
public struct NavigationEngine: Sendable {
    private var route: Route
    private var progress: RouteProgress
    private let config: NavConfig
    private var snap: Snap?
    private var stepIndex = 0
    private var offRouteSince: Date?
    private var lastRerouteAt: Date?
    private var hasArrived = false

    public init(route: Route, config: NavConfig = .default) {
        self.route = route
        self.progress = RouteProgress(route: route)
        self.config = config
    }

    public mutating func update(_ fix: Fix) -> NavState? {
        guard fix.accuracy <= config.maxAccuracy else { return nil }
        if hasArrived, let snap { return state(phase: .arrived, snap: snap, shouldReroute: false) }
        return advance(fix)
    }

    /// Đổi lộ trình mới: đặt lại bám, bước và bộ đếm lệch; giữ nhịp xin tính lại để không dội yêu cầu.
    public mutating func replaceRoute(_ route: Route) {
        self.route = route
        progress = RouteProgress(route: route)
        snap = nil
        stepIndex = 0
        offRouteSince = nil
        hasArrived = false
    }

    private mutating func advance(_ fix: Fix) -> NavState {
        let current = resolveSnap(fix)
        snap = current
        stepIndex = max(stepIndex, step(at: current.distanceAlong))
        let onRoute = current.crossTrack <= config.offRouteMeters
        if onRoute, remaining(from: current) <= config.arriveMeters {
            hasArrived = true
            return state(phase: .arrived, snap: current, shouldReroute: false)
        }
        let phase = trackDeviation(onRoute: onRoute, at: fix.timestamp)
        let shouldReroute = phase == .offRoute && claimRerouteSlot(at: fix.timestamp)
        return state(phase: phase, snap: current, shouldReroute: shouldReroute)
    }

    /// Bám theo hướng + vị trí trước; nếu lệch thì thử bỏ hướng (course trễ sau khúc cua gắt),
    /// rồi bỏ luôn vị trí trước (mất GPS lâu hơn cửa sổ). Lấy kết quả đầu tiên còn trong ngưỡng.
    private func resolveSnap(_ fix: Fix) -> Snap {
        let first = progress.snap(fix.coordinate, heading: fix.course, after: snap)
        if first.crossTrack <= config.offRouteMeters { return first }
        let withoutHeading = progress.snap(fix.coordinate, after: snap)
        if withoutHeading.crossTrack <= config.offRouteMeters { return withoutHeading }
        let global = progress.snap(fix.coordinate, after: nil)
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

    private func state(phase: NavPhase, snap: Snap, shouldReroute: Bool) -> NavState {
        let remaining = remaining(from: snap)
        let next = route.steps.indices.contains(stepIndex + 1) ? route.steps[stepIndex + 1] : nil
        return NavState(
            phase: phase,
            stepIndex: stepIndex,
            maneuver: next?.maneuver ?? .arrive,
            instruction: (next ?? route.steps.last)?.instruction ?? "",
            metersToManeuver: next.map { max(position(of: $0) - snap.distanceAlong, 0) } ?? remaining,
            metersRemaining: remaining,
            shouldReroute: shouldReroute
        )
    }
}
