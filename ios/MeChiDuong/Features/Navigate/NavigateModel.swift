import MapKit
import NavCore
import Observation

/// Nối engine dẫn đường, thông báo khúc rẽ, tính lại đường và log chuyến đi. Việc gọi dịch vụ luôn nằm
/// ngoài bước cập nhật trạng thái.
@MainActor @Observable
final class NavigateModel {
    static let rerouteFailedBanner = "Không tính lại được đường"
    static let notificationsOffBanner = "Thông báo đang tắt nên đồng hồ sẽ không rung. Bật lại trong Cài đặt."

    let destination: MKMapItem
    private(set) var state: NavState?
    private(set) var isFinished = false
    private(set) var logURL: URL?
    private var rerouteFailed = false
    private var notificationsOff = false
    @ObservationIgnored private var hasArrived = false

    @ObservationIgnored private var engine: NavigationEngine
    @ObservationIgnored private var policy: NotifyPolicy
    @ObservationIgnored private var rerouteTask: Task<Void, Never>?
    @ObservationIgnored private var closing: Task<URL?, Never>?
    @ObservationIgnored private var tripLog: TripLogWriter?
    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private let config: NavConfig
    @ObservationIgnored private let routes: MapKitRouteService
    @ObservationIgnored private let location: LocationService
    @ObservationIgnored private let notify: NotifyLink
    @ObservationIgnored private let logger: TripLogger

    private let initialRoute: Route

    init(
        destination: MKMapItem, route: Route, routes: MapKitRouteService, location: LocationService,
        notify: NotifyLink, logger: TripLogger, config: NavConfig = .default
    ) {
        self.destination = destination
        self.routes = routes
        self.location = location
        self.notify = notify
        self.logger = logger
        self.config = config
        initialRoute = route
        engine = NavigationEngine(route: route, config: config)
        policy = NotifyPolicy(config: config)
    }

    var banner: String? {
        if rerouteFailed { return Self.rerouteFailedBanner }
        return notificationsOff ? Self.notificationsOffBanner : nil
    }

    /// Xin quyền thông báo trước, rồi mới nhận vị trí để cảnh báo đầu tiên không rơi vào khoảng chưa được phép.
    func start() {
        guard !hasStarted else { return }
        hasStarted = true
        tripLog = TripLogWriter(logger: logger, destination: destination.displayName)
        record(route: initialRoute)
        Task { [weak self] in await self?.requestPermissionThenTrack() }
    }

    private func requestPermissionThenTrack() async {
        let granted = await notify.requestPermission()
        notificationsOff = !granted
        record("thông báo: \(granted ? "được phép" : "bị tắt")")
        guard !isFinished else { return }
        location.start { [weak self] fix in self?.handle(fix) }
    }

    /// Dừng dẫn đường (hoặc đã đến nơi), đóng log và trả đường dẫn để chia sẻ; gọi lại nhiều lần vẫn an toàn.
    @discardableResult
    func stop() async -> URL? {
        halt()
        let task = closing ?? Task { await tripLog?.close() }
        closing = task
        logURL = await task.value
        return logURL
    }

    private func halt() {
        guard !isFinished else { return }
        isFinished = true
        location.stop()
        rerouteTask?.cancel()
    }

    private func handle(_ fix: Fix) {
        guard !isFinished, !hasArrived else { return }
        let newState = engine.update(fix)
        record(TripLogLine.fix(fix, state: newState))
        guard let newState else { return }
        state = newState
        if newState.phase == .navigating { rerouteFailed = false }
        let alert = policy.evaluate(newState)
        if newState.phase == .arrived { return arrive(alert) }
        if let alert { Task { await deliver(alert) } }
        if newState.shouldReroute { reroute(from: fix) }
    }

    /// Báo đến nơi xong mới dừng vị trí nền: dừng sớm thì app có thể bị treo trước khi thông báo kịp gửi.
    private func arrive(_ alert: Alert?) {
        hasArrived = true
        Task {
            if let alert { await deliver(alert) }
            await stop()
        }
    }

    private func deliver(_ alert: Alert) async {
        record(TripLogLine.alert(alert))
        do {
            try await notify.post(alert)
        } catch {
            record("thông báo lỗi: \(error.localizedDescription)")
        }
    }

    private func reroute(from fix: Fix) {
        guard rerouteTask == nil else { return }
        record("tính lại đường từ \(fix.coordinate.lat),\(fix.coordinate.lon)")
        rerouteTask = Task {
            await applyReroute(from: fix.coordinate)
            rerouteTask = nil
        }
    }

    /// Thất bại thì giữ nguyên lộ trình cũ; thành công thì đổi lộ trình và lập `NotifyPolicy` mới (engine đặt lại bước).
    private func applyReroute(from origin: Coordinate) async {
        do {
            let route = try await routes.route(from: origin, to: destination)
            guard !isFinished else { return }
            engine.replaceRoute(route)
            policy = NotifyPolicy(config: config, primed: true)
            rerouteFailed = false
            record("tính lại đường xong: \(route.steps.count) bước, \(Int(route.distance)) m")
            record(route: route)
        } catch is CancellationError {
            return
        } catch {
            guard !isFinished else { return }
            rerouteFailed = true
            record("tính lại đường lỗi: \(error.localizedDescription)")
        }
    }

    private func record(route: Route) {
        TripLogLine.route(route).forEach(record)
    }

    private func record(_ event: String) {
        tripLog?.log(event)
    }
}
