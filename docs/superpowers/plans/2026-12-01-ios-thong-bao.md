# me-chi-duong — Kế hoạch 1: app iPhone + cách B (thông báo) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** App iPhone chọn điểm đến, tính đường xe máy (né cao tốc), bám GPS khi điện thoại nằm trong túi, và bắn thông báo ở mỗi khúc rẽ để Huawei Health chuyển sang GT 4 kèm rung.

**Architecture:** Toàn bộ logic dẫn đường (hình học, suy mũi tên, bám tiến độ trên lộ trình, lệch đường, ngưỡng thông báo) nằm trong Swift package thuần `NavCore`, test bằng `swift test` trên Mac, không phụ thuộc MapKit/CoreLocation. App SwiftUI `MeChiDuong` (project sinh bằng XcodeGen) chỉ nối CoreLocation, MapKit và UserNotifications vào `NavCore`.

**Tech Stack:** Swift 6.4, SwiftUI, Observation (`@Observable`), Swift Testing, MapKit, CoreLocation, UserNotifications, XcodeGen 2.49 (`brew install xcodegen`).

**Spec:** `docs/superpowers/specs/2026-12-01-me-chi-duong-design.md`

**Ngoài phạm vi kế hoạch này** (Kế hoạch 2, làm khi Huawei duyệt quyền P2P): `WatchLink`/WearEngineSDK, giao thức tin nhắn §5.3, app đồng hồ `watch/`, màn Cài đặt chọn chế độ gửi, ping mở app đồng hồ, tuỳ chọn giữ màn hình sáng.

## Global Constraints

- iOS deployment target **17.0** (iPhone 13 chạy được); `NavCore` platforms `.iOS(.v17), .macOS(.v14)`.
- Bundle id **`ai.autonomous.mechiduong`**, `DEVELOPMENT_TEAM = 54DJVWMJCC`, `PRODUCT_NAME = MeChiDuong` (ASCII — tên có dấu làm codesign chết); tên hiển thị `CFBundleDisplayName = Mẹ Chỉ Đường`.
- Tính đường: `MKDirections`, `transportType = .automobile`, `highwayPreference = .avoid`. Không Google, không key.
- Mọi chữ hiện cho người dùng bằng **tiếng Việt**.
- Swift 6 strict concurrency: model trong `NavCore` là `struct` `Sendable`.
- File ≤ ~200 dòng; view ≤ ~150 dòng; tách logic ra model/hook.
- `ios/MeChiDuong.xcodeproj/` không commit (sinh từ `ios/project.yml`).
- Hằng số dẫn đường đặt một chỗ trong `NavConfig` (Task 4), không gõ lại literal.

## Review Focus

1. **GPS nhảy quanh khúc rẽ** — vị trí dao động ±15 m quanh điểm rẽ: bước hiện tại không được lùi lại, thông báo không bắn hai lần. → test ở Task 4 và Task 5.
2. **Lộ trình tự cắt/đi lại cùng con đường** (đi ra rồi quay đầu về cùng phố): bám tiến độ không được nhảy sang đoạn chiều về. → test ở Task 3.
3. **GPS kém** (`horizontalAccuracy` > 50 m, gầm cầu vượt/hầm): bỏ qua mẫu đó, không tính là lệch đường, không bão tính lại. → test ở Task 4.
4. **Hai khúc rẽ sát nhau** (bước dài < 30 m): thông báo khúc sau không bị nuốt. → test ở Task 5.
5. **Tính lại đường thất bại giữa chuyến** (mất mạng): giữ lộ trình cũ, hiện "Không tính lại được đường", thử lại có giới hạn, không crash. → test ở Task 4 (giới hạn tần suất) và Task 8 (giữ lộ trình cũ).

---

## File Structure

```
ios/
  project.yml                         XcodeGen: target app + package NavCore
  Packages/NavCore/
    Package.swift
    Sources/NavCore/
      Geo.swift                       Coordinate, khoảng cách, hướng, chiếu toạ độ cục bộ
      RouteModels.swift               Route, RouteStep, Maneuver
      ManeuverClassifier.swift        góc rẽ → Maneuver
      RouteProgress.swift             bám vị trí lên polyline
      NavConfig.swift                 mọi ngưỡng dẫn đường
      NavigationEngine.swift          máy trạng thái chuyến đi → NavState
      NotifyPolicy.swift              khi nào bắn thông báo + nội dung
      RouteService.swift              protocol tính đường
    Tests/NavCoreTests/
      GeoTests.swift  ManeuverClassifierTests.swift  RouteProgressTests.swift
      NavigationEngineTests.swift  NotifyPolicyTests.swift  Fixtures.swift
  MeChiDuong/
    App/MeChiDuongApp.swift  App/AppRouter.swift
    Services/LocationService.swift  Services/MapKitRouteService.swift
    Services/NotifyLink.swift  Services/TripLogger.swift
    Features/Search/SearchView.swift  Features/Search/SearchModel.swift
    Features/Preview/RoutePreviewView.swift
    Features/Navigate/NavigateView.swift  Features/Navigate/NavigateModel.swift
    Features/Navigate/ManeuverGlyph.swift
    Resources/Info.plist  Resources/MeChiDuong.entitlements
docs/wear-engine-don-xin.md           nội dung đơn xin quyền Wear Engine
README.md                             thêm mục cài đặt lần đầu
```

---

### Task 1: Package `NavCore` + hình học cơ bản

**Files:**
- Create: `ios/Packages/NavCore/Package.swift`, `Sources/NavCore/Geo.swift`
- Test: `Tests/NavCoreTests/GeoTests.swift`

**Interfaces:**
- Produces:
  - `public struct Coordinate: Sendable, Equatable { public var lat: Double; public var lon: Double }`
  - `public func distance(_ a: Coordinate, _ b: Coordinate) -> Double` — mét, haversine, R = 6_371_000
  - `public func bearing(_ a: Coordinate, _ b: Coordinate) -> Double` — độ, [0, 360), 0 = Bắc, theo chiều kim đồng hồ
  - `public func angleDelta(from: Double, to: Double) -> Double` — chênh hướng chuẩn hoá về (-180, 180], dương = rẽ phải
  - `public struct LocalPoint: Sendable, Equatable { public var x: Double; public var y: Double }` — mét, x = Đông, y = Bắc
  - `public func project(_ c: Coordinate, origin: Coordinate) -> LocalPoint` — equirectangular quanh `origin`

- [ ] **Step 1: Tạo `Package.swift`** — tên `NavCore`, swift-tools 6.0, platforms `.iOS(.v17), .macOS(.v14)`, một library + một test target, không dependency.
- [ ] **Step 2: Viết test hỏng**

```swift
// hai điểm cách ~385 m theo hướng Đông–Tây
@Test func distanceKnownPair() {
  let a = Coordinate(lat: 21.0287, lon: 105.8524), b = Coordinate(lat: 21.0288, lon: 105.8487)
  #expect(abs(distance(a, b) - 384) < 10)
}
@Test func bearingCardinal() {
  let o = Coordinate(lat: 21, lon: 105)
  #expect(abs(bearing(o, Coordinate(lat: 21.01, lon: 105)) - 0) < 0.5)
  #expect(abs(bearing(o, Coordinate(lat: 21, lon: 105.01)) - 90) < 0.5)
}
@Test func angleDeltaWraps() {
  #expect(angleDelta(from: 350, to: 10) == 20)
  #expect(angleDelta(from: 10, to: 350) == -20)
  #expect(angleDelta(from: 0, to: 180) == 180)
}
@Test func projectEastNorth() {
  let o = Coordinate(lat: 21, lon: 105)
  let p = project(Coordinate(lat: 21.001, lon: 105.001), origin: o)
  #expect(abs(p.y - 111.2) < 1); #expect(abs(p.x - 103.8) < 1)
}
```

- [ ] **Step 3: Chạy** `cd ios/Packages/NavCore && swift test` — Expected: FAIL (chưa có symbol).
- [ ] **Step 4: Viết `Geo.swift`** theo Interfaces.
- [ ] **Step 5: Chạy** `swift test` — Expected: 4 test PASS.
- [ ] **Step 6: Commit** `feat(navcore): hình học cơ bản`

---

### Task 2: Model lộ trình + suy mũi tên từ hình học

MapKit không trả loại rẽ, nên mũi tên suy từ góc (spec §5.2).

**Files:**
- Create: `Sources/NavCore/RouteModels.swift`, `Sources/NavCore/ManeuverClassifier.swift`
- Test: `Tests/NavCoreTests/ManeuverClassifierTests.swift`, `Tests/NavCoreTests/Fixtures.swift`

**Interfaces:**
- Consumes: `Coordinate`, `distance`, `bearing`, `angleDelta` (Task 1)
- Produces:
  - `public enum Maneuver: String, Sendable { case straight = "S", slightLeft = "SL", left = "L", sharpLeft = "HL", uTurnLeft = "UL", slightRight = "SR", right = "R", sharpRight = "HR", uTurnRight = "UR", arrive = "END" }` — rawValue là mã mũi tên dùng lại ở Kế hoạch 2
  - `public struct RouteStep: Sendable { public var startIndex: Int; public var instruction: String; public var distance: Double; public var maneuver: Maneuver }` — `startIndex` = chỉ số điểm trong `Route.points` nơi bước bắt đầu
  - `public struct Route: Sendable { public var points: [Coordinate]; public var steps: [RouteStep]; public var distance: Double; public var expectedTime: TimeInterval }`
  - `public enum ManeuverClassifier { public static func classify(turnAngle: Double) -> Maneuver; public static func turnAngle(points: [Coordinate], at index: Int, lookaround: Double = 20) -> Double }`
  - `Fixtures` (chỉ trong test): `static func lShapeRoute() -> Route` — đi Bắc 300 m rồi rẽ phải đi Đông 200 m, 2 bước + bước đến nơi

- [ ] **Step 1: Viết test hỏng**

```swift
@Test(arguments: [(0.0, Maneuver.straight), (19, .straight), (35, .slightRight), (90, .right),
                  (125, .sharpRight), (170, .uTurnRight), (-35, .slightLeft), (-90, .left),
                  (-125, .sharpLeft), (-170, .uTurnLeft)])
func classifyBuckets(angle: Double, expected: Maneuver) {
  #expect(ManeuverClassifier.classify(turnAngle: angle) == expected)
}
@Test func turnAngleOfLShapeIsRight() {
  let r = Fixtures.lShapeRoute()
  #expect(abs(ManeuverClassifier.turnAngle(points: r.points, at: r.steps[1].startIndex) - 90) < 5)
}
```

- [ ] **Step 2: Chạy** `swift test` — Expected: FAIL.
- [ ] **Step 3: Viết `ManeuverClassifier`** — ngưỡng theo |góc|: `< 20` thẳng, `< 60` chếch, `< 110` rẽ, `< 150` rẽ gắt, còn lại quay đầu; dấu âm = trái. `turnAngle` lấy hướng vào = `bearing` từ điểm cách `index` ~`lookaround` m về trước tới điểm `index`, hướng ra = từ `index` tới điểm cách ~`lookaround` m về sau (đi dọc polyline, không lấy điểm kề vì MapKit có điểm dày đặc).
- [ ] **Step 4: Chạy** `swift test` — Expected: PASS.
- [ ] **Step 5: Commit** `feat(navcore): model lộ trình và suy mũi tên`

---

### Task 3: Bám tiến độ trên lộ trình

**Files:**
- Create: `Sources/NavCore/RouteProgress.swift`
- Test: `Tests/NavCoreTests/RouteProgressTests.swift`

**Interfaces:**
- Consumes: `Route`, `Coordinate`, `project`, `distance`
- Produces:
  - `public struct Snap: Sendable, Equatable { public var segmentIndex: Int; public var distanceAlong: Double; public var crossTrack: Double }` — `distanceAlong` tính từ đầu lộ trình (m), `crossTrack` = khoảng cách vuông góc tới lộ trình (m)
  - `public struct RouteProgress: Sendable { public init(route: Route); public let cumulative: [Double]; public func snap(_ c: Coordinate, after previous: Snap?, window: Double = 150) -> Snap }`

- [ ] **Step 1: Viết test hỏng**

```swift
@Test func snapMidFirstLeg() {
  let p = RouteProgress(route: Fixtures.lShapeRoute())
  let s = p.snap(Fixtures.offset(Fixtures.lShapeRoute(), along: 150, east: 8), after: nil)
  #expect(abs(s.distanceAlong - 150) < 3); #expect(abs(s.crossTrack - 8) < 1)
}
// Review Focus 2: lộ trình đi Bắc 300 m rồi quay đầu đi Nam cùng phố
@Test func outAndBackDoesNotJumpToReturnLeg() {
  let r = Fixtures.outAndBackRoute(); let p = RouteProgress(route: r)
  let prev = p.snap(Fixtures.offset(r, along: 80, east: 0), after: nil)
  let s = p.snap(Fixtures.offset(r, along: 100, east: 0), after: prev)
  #expect(abs(s.distanceAlong - 100) < 3)          // không nhảy sang ~500 m ở chiều về
}
```

- [ ] **Step 2: Thêm vào `Fixtures`** `outAndBackRoute()` và `offset(_ route: Route, along: Double, east: Double) -> Coordinate` (điểm nằm trên lộ trình tại `along` m, dịch `east` m sang Đông).
- [ ] **Step 3: Chạy** `swift test` — Expected: FAIL.
- [ ] **Step 4: Viết `RouteProgress`** — chiếu điểm lên từng đoạn trong toạ độ cục bộ quanh điểm cần bám; khi có `previous` chỉ xét các đoạn có `distanceAlong` trong `[previous.distanceAlong - 20, previous.distanceAlong + window]`; không có `previous` thì xét hết, lấy `crossTrack` nhỏ nhất.
- [ ] **Step 5: Chạy** `swift test` — Expected: PASS.
- [ ] **Step 6: Commit** `feat(navcore): bám tiến độ trên lộ trình`

---

### Task 4: `NavigationEngine` — bước hiện tại, lệch đường, đến nơi

**Files:**
- Create: `Sources/NavCore/NavConfig.swift`, `Sources/NavCore/NavigationEngine.swift`, `Sources/NavCore/RouteService.swift`
- Test: `Tests/NavCoreTests/NavigationEngineTests.swift`

**Interfaces:**
- Consumes: `Route`, `RouteStep`, `RouteProgress`, `Snap`
- Produces:
  - `public struct NavConfig: Sendable { public var offRouteMeters = 40.0; public var offRouteSeconds = 5.0; public var maxAccuracy = 50.0; public var arriveMeters = 25.0; public var rerouteMinInterval = 10.0; public var alertThresholds: [Double] = [300, 100, 30]; public static let `default` = NavConfig() }`
  - `public struct Fix: Sendable { public var coordinate: Coordinate; public var accuracy: Double; public var timestamp: Date }`
  - `public enum NavPhase: Sendable, Equatable { case navigating, offRoute, arrived }`
  - `public struct NavState: Sendable, Equatable { public var phase: NavPhase; public var stepIndex: Int; public var maneuver: Maneuver; public var instruction: String; public var metersToManeuver: Double; public var metersRemaining: Double; public var shouldReroute: Bool }` — `maneuver`/`instruction` là của khúc rẽ **kế tiếp** (bước `stepIndex + 1`, hoặc `.arrive` ở bước cuối)
  - `public struct NavigationEngine: Sendable { public init(route: Route, config: NavConfig = .default); public mutating func update(_ fix: Fix) -> NavState?; public mutating func replaceRoute(_ route: Route) }` — trả `nil` khi bỏ qua mẫu GPS kém
  - `public protocol RouteService: Sendable { func route(from: Coordinate, to: Coordinate) async throws -> Route }`

- [ ] **Step 1: Viết test hỏng** (dùng `Fixtures.lShapeRoute()` và một hàm tạo `Fix` theo `along`/`east`/giây):

```swift
@Test func approachingTurnCountsDown() {           // ở 200 m: còn 100 m tới khúc rẽ phải
  var e = NavigationEngine(route: Fixtures.lShapeRoute())
  let s = e.update(Fixtures.fix(along: 200, t: 0))!
  #expect(s.maneuver == .right); #expect(abs(s.metersToManeuver - 100) < 3)
}
@Test func jitterAroundTurnNeverStepsBack() {      // Review Focus 1
  var e = NavigationEngine(route: Fixtures.lShapeRoute())
  var maxStep = 0
  for (i, a) in [290.0, 305, 295, 312, 298, 320].enumerated() {
    let s = e.update(Fixtures.fix(along: a, t: Double(i)))!
    #expect(s.stepIndex >= maxStep); maxStep = s.stepIndex
  }
}
@Test func offRouteNeedsSustainedDeviation() {
  var e = NavigationEngine(route: Fixtures.lShapeRoute())
  #expect(e.update(Fixtures.fix(along: 100, east: 60, t: 0))!.phase == .navigating)
  #expect(e.update(Fixtures.fix(along: 105, east: 60, t: 6))!.phase == .offRoute)
}
@Test func poorAccuracyIgnored() {                 // Review Focus 3
  var e = NavigationEngine(route: Fixtures.lShapeRoute())
  #expect(e.update(Fixtures.fix(along: 100, east: 80, t: 0, accuracy: 65)) == nil)
}
@Test func rerouteRequestThrottled() {             // Review Focus 5
  var e = NavigationEngine(route: Fixtures.lShapeRoute())
  let flags = (0..<12).map { e.update(Fixtures.fix(along: 100, east: 60, t: Double($0)))!.shouldReroute }
  #expect(flags.filter { $0 }.count == 1)           // giây 5 bật, giây 6–11 chưa đủ 10 s
}
@Test func arrives() {
  var e = NavigationEngine(route: Fixtures.lShapeRoute())
  #expect(e.update(Fixtures.fix(along: 490, t: 0))!.phase == .arrived)
}
```

- [ ] **Step 2: Thêm vào `Fixtures`** `fix(along: Double, east: Double = 0, t: Double, accuracy: Double = 5) -> Fix` (dùng `offset` của Task 3, `timestamp = Date(timeIntervalSince1970: t)`). Chạy `swift test` — Expected: FAIL.
- [ ] **Step 3: Viết `NavConfig`, `RouteService`, `NavigationEngine`** — bỏ mẫu có `accuracy > maxAccuracy`; `stepIndex` = bước cuối cùng có `cumulative[startIndex] <= distanceAlong` và chỉ tăng; lệch đường khi `crossTrack > offRouteMeters` liên tục ≥ `offRouteSeconds`; `shouldReroute` bật khi đang `offRoute` và đã qua `rerouteMinInterval` kể từ lần bật trước; `replaceRoute` đặt lại snap và trạng thái lệch.
- [ ] **Step 4: Chạy** `swift test` — Expected: PASS.
- [ ] **Step 5: Commit** `feat(navcore): máy trạng thái dẫn đường`

---

### Task 5: `NotifyPolicy` — khi nào bắn thông báo

**Files:**
- Create: `Sources/NavCore/NotifyPolicy.swift`
- Test: `Tests/NavCoreTests/NotifyPolicyTests.swift`

**Interfaces:**
- Consumes: `NavState`, `NavConfig.alertThresholds`, `Maneuver`
- Produces:
  - `public struct Alert: Sendable, Equatable { public var stepIndex: Int; public var threshold: Double; public var title: String; public var body: String }`
  - `public struct NotifyPolicy: Sendable { public init(config: NavConfig = .default); public mutating func evaluate(_ s: NavState) -> Alert? }`
  - `public extension Maneuver { var glyph: String }` — `↑ ↖ ← ↙ ↶ ↗ → ↘ ↷ ⚑` theo thứ tự case

Nội dung: `title` = `"\(glyph) \(mét làm tròn 10) m"` (ngưỡng nhỏ nhất ghi `"\(glyph) Ngay bây giờ"`), `body` = `instruction`; đến nơi: title `"⚑ Đã đến nơi"`, body rỗng.

- [ ] **Step 1: Viết test hỏng**

```swift
@Test func firesEachThresholdOnce() {
  var p = NotifyPolicy()
  let fired = [320.0, 290, 280, 95, 90, 25, 20].compactMap { p.evaluate(Fixtures.state(step: 0, toTurn: $0)) }
  #expect(fired.map(\.threshold) == [300, 100, 30])
}
@Test func shortStepFiresOnlySmallestApplicable() {   // Review Focus 4
  var p = NotifyPolicy()
  _ = p.evaluate(Fixtures.state(step: 0, toTurn: 10))
  let a = p.evaluate(Fixtures.state(step: 1, toTurn: 22))
  #expect(a?.threshold == 30); #expect(a?.title == "→ Ngay bây giờ")
}
@Test func jitterDoesNotRefire() {                    // Review Focus 1
  var p = NotifyPolicy()
  let fired = [95.0, 105, 96, 104].compactMap { p.evaluate(Fixtures.state(step: 0, toTurn: $0)) }
  #expect(fired.count == 1)
}
@Test func titleRoundsToTen() {
  var p = NotifyPolicy()
  #expect(p.evaluate(Fixtures.state(step: 0, toTurn: 287))?.title == "→ 290 m")
}
```

- [ ] **Step 2: Thêm vào `Fixtures`** `state(step: Int, toTurn: Double) -> NavState` (phase `.navigating`, maneuver `.right`, instruction `"Rẽ phải"`). Chạy `swift test` — Expected: FAIL.
- [ ] **Step 3: Viết `NotifyPolicy`** — nhớ tập ngưỡng đã bắn theo `stepIndex`; với mỗi `NavState` chọn ngưỡng **nhỏ nhất** mà `metersToManeuver <= ngưỡng` và chưa bắn, đánh dấu luôn mọi ngưỡng lớn hơn là đã bắn; `phase == .arrived` bắn một lần.
- [ ] **Step 4: Chạy** `swift test` — Expected: PASS (toàn bộ NavCore).
- [ ] **Step 5: Commit** `feat(navcore): chính sách thông báo khúc rẽ`

---

### Task 6: Khung app + dịch vụ vị trí, tính đường, thông báo, log

**Files:**
- Create: `ios/project.yml`, `ios/MeChiDuong/App/MeChiDuongApp.swift`, `ios/MeChiDuong/Services/{LocationService,MapKitRouteService,NotifyLink,TripLogger}.swift`, `ios/MeChiDuong/Resources/{Info.plist,MeChiDuong.entitlements}`

**Interfaces:**
- Consumes: `RouteService`, `Route`, `RouteStep`, `ManeuverClassifier`, `Fix`, `Alert`
- Produces:
  - `@MainActor @Observable final class LocationService { var authorization: CLAuthorizationStatus; func requestPermission(); func start(onFix: @escaping (Fix) -> Void); func stop() }`
  - `struct MapKitRouteService: RouteService` — cũng có `func route(from: Coordinate, to: MKMapItem) async throws -> Route` dùng ở Preview
  - `@MainActor final class NotifyLink { func requestPermission() async -> Bool; func post(_ alert: Alert) }`
  - `actor TripLogger { func start(destination: String); func log(_ event: String); func finish() -> URL? }` — file JSON Lines trong `Documents/trips/yyyy-MM-dd-HHmm.jsonl`

- [ ] **Step 1: `project.yml`** — 1 target `MeChiDuong` (iOS 17, Global Constraints), local package `Packages/NavCore`, `Info.plist` có `UIBackgroundModes: [location]`, `NSLocationWhenInUseUsageDescription` = "Cần vị trí để dẫn đường, kể cả khi điện thoại nằm trong túi.", entitlement `com.apple.developer.usernotifications.time-sensitive = true`.
- [ ] **Step 2: Sinh project và build vỏ rỗng** — `brew install xcodegen` (nếu thiếu), `cd ios && xcodegen generate && xcodebuild -scheme MeChiDuong -destination 'generic/platform=iOS Simulator' build | tail -3` — Expected: `** BUILD SUCCEEDED **`.
- [ ] **Step 3: `LocationService`** — `CLLocationManager`, `desiredAccuracy = kCLLocationAccuracyBestForNavigation`, `activityType = .automotiveNavigation`, `allowsBackgroundLocationUpdates = true`, `pausesLocationUpdatesAutomatically = false`, `showsBackgroundLocationIndicator = true`; quyền "Khi dùng app" là đủ vì chuyến luôn bắt đầu ở foreground.
- [ ] **Step 4: `MapKitRouteService`** — `MKDirections.Request` theo Global Constraints, `requestsAlternateRoutes = false`; đổi `MKRoute` → `Route`: nối polyline các bước thành `points` (bỏ điểm trùng ở chỗ nối), ghi `startIndex` mỗi bước, `maneuver = ManeuverClassifier.classify(turnAngle: turnAngle(points:at:))`, bước cuối `.arrive`; bỏ bước rỗng `distance == 0` ở đầu MapKit hay trả. Lỗi → ném `RouteError.noRoute` / `.network` (enum trong cùng file, có `localizedDescription` tiếng Việt).
- [ ] **Step 5: `NotifyLink`** — `UNUserNotificationCenter`, xin `[.alert, .sound]`; mỗi `Alert` là một request id cố định `"nav"` (thay thông báo cũ, không chồng chất), `interruptionLevel = .timeSensitive`; delegate `willPresent` trả `[.banner, .sound]` để vẫn hiện khi app đang mở.
- [ ] **Step 6: `TripLogger`** — mỗi dòng `{"t": ISO8601, "e": event}`.
- [ ] **Step 7: Build** như Step 2 — Expected: `** BUILD SUCCEEDED **`, 0 warning concurrency.
- [ ] **Step 8: Commit** `feat(ios): khung app và dịch vụ vị trí/đường/thông báo`

---

### Task 7: Màn tìm điểm đến + xem lộ trình

**Files:**
- Create: `ios/MeChiDuong/App/AppRouter.swift`, `Features/Search/{SearchView,SearchModel}.swift`, `Features/Preview/RoutePreviewView.swift`

**Interfaces:**
- Consumes: `MapKitRouteService`, `LocationService`, `Route`
- Produces:
  - `@MainActor @Observable final class AppRouter { enum Screen { case search, preview(MKMapItem, Route), navigate(MKMapItem, Route) }; var screen: Screen }`
  - `@MainActor @Observable final class SearchModel { var query: String; private(set) var results: [MKMapItem]; private(set) var error: String? ; func search() async }` — `MKLocalSearch` với `region` quanh vị trí hiện tại, debounce 300 ms

- [ ] **Step 1: `SearchModel` + `SearchView`** — ô tìm "Đi đâu?", danh sách tên + địa chỉ; lỗi/không có kết quả hiện "Không tìm thấy địa điểm".
- [ ] **Step 2: `RoutePreviewView`** — `Map` vẽ `MapPolyline` lộ trình, dòng "`x,y km · z phút`", nút **Đi** (to, dễ bấm khi đeo găng); lỗi tính đường hiện thông điệp từ `RouteError` + nút "Thử lại".
- [ ] **Step 3: Build** — Expected: `** BUILD SUCCEEDED **`.
- [ ] **Step 4: Chạy thử trên simulator** (Features > Location > Custom: 21.0287, 105.8524), tìm "Nhà hát lớn", xem có lộ trình và nút Đi. Chụp màn hình.
- [ ] **Step 5: Commit** `feat(ios): tìm điểm đến và xem lộ trình`

---

### Task 8: Màn dẫn đường — nối engine, thông báo, tính lại, log

**Files:**
- Create: `Features/Navigate/{NavigateModel,NavigateView,ManeuverGlyph}.swift`, `ios/MeChiDuong/Resources/thu-ha-noi.gpx` (chỉ dùng khi chạy thử, không đóng gói vào app)

**Interfaces:**
- Consumes: `NavigationEngine`, `NotifyPolicy`, `NotifyLink`, `LocationService`, `MapKitRouteService`, `TripLogger`, `Maneuver.glyph`
- Produces: `@MainActor @Observable final class NavigateModel { init(destination: MKMapItem, route: Route, ...services); private(set) var state: NavState?; private(set) var banner: String?; func start(); func stop() -> URL? }`

- [ ] **Step 1: `NavigateModel`** — mỗi `Fix`: `engine.update` → nếu có `state` thì `policy.evaluate` → `notify.post`; ghi log fix/alert. Khi `shouldReroute`: gọi `route(from: fix, to: destination)` trong `Task`; thành công → `engine.replaceRoute` + policy mới + log; thất bại → **giữ lộ trình cũ**, `banner = "Không tính lại được đường"`, log lỗi (Review Focus 5). Không làm side effect bên trong closure cập nhật state.
- [ ] **Step 2: `NavigateView`** — mũi tên to (`ManeuverGlyph` vẽ SF Symbol theo `Maneuver`: `arrow.up`, `arrow.up.left`, `arrow.turn.up.left`, `arrow.uturn.left`, …, `flag.checkered`), số mét, `instruction`, km còn lại, banner, nút **Dừng**; khi dừng hiện nút "Chia sẻ log chuyến đi" (`ShareLink` tới URL từ `stop()`).
- [ ] **Step 3: Build** — Expected: `** BUILD SUCCEEDED **`.
- [ ] **Step 4: Chạy thử trên simulator** bằng GPX giả (`ios/MeChiDuong/Resources/thu-ha-noi.gpx`, ~1,5 km quanh Hồ Gươm, có 3 khúc rẽ), khoá màn hình simulator: thông báo vẫn hiện ở 300/100/30 m và khi đến nơi.
- [ ] **Step 5: Commit** `feat(ios): màn dẫn đường và thông báo khúc rẽ`

---

### Task 9: Đơn xin Wear Engine + hướng dẫn cài đặt lần đầu

**Files:**
- Create: `docs/wear-engine-don-xin.md`
- Modify: `README.md`

- [ ] **Step 1: `docs/wear-engine-don-xin.md`** — từng bước trên developer.huawei.com (App services → Wear Engine → Apply → iOS app), quyền chọn: Device manager + **Communications management (P2P)**; mô tả mục đích bằng tiếng Anh soạn sẵn; bundle id; callback scheme `mechiduong://wearengine`; ghi chú tài khoản cá nhân có thể không được P2P → khi đó dừng ở cách B (spec §4).
- [ ] **Step 2: README mục "Cài lần đầu"** — `xcodegen generate`, mở Xcode chạy lên iPhone; trong app **Huawei Health → Thiết bị → Thông báo → bật "Mẹ Chỉ Đường"**; iPhone Cài đặt → Thông báo → Mẹ Chỉ Đường → bật "Nhạy cảm thời gian".
- [ ] **Step 3: Commit** `docs: đơn xin Wear Engine và hướng dẫn cài đặt`

---

### Task 10: Mốc thử trên đường (chủ app làm)

- [ ] **Step 1:** Build lên iPhone 13 (`xcodebuild -scheme MeChiDuong -destination 'platform=iOS,name=<iPhone>'` hoặc Xcode Run). Nếu lỗi ký: đọc hết các dòng `error:` (bộ nhớ: Xcode hay tự đăng xuất, có lần cert bị revoke nấp ở dưới).
- [ ] **Step 2:** Chủ app chạy một chuyến xe máy thật ≥ 3 khúc rẽ, điện thoại khoá trong túi, rồi gửi log chuyến đi.
- [ ] **Step 3:** Đọc log, đối chiếu: thông báo có tới trước khúc rẽ không, mũi tên suy từ hình học có đúng không, có tính lại đường thừa không (rủi ro 7 trong spec). Ghi kết quả vào `docs/thu-duong-2026-12.md`, chỉnh `NavConfig` nếu cần (kèm test).
