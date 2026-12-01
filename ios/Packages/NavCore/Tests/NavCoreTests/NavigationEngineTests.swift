import Foundation
import Testing
import NavCore

struct NavigationEngineTests {
    @Test func approachingTurnCountsDown() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        let s = e.update(Fixtures.fix(along: 200, t: 0))!
        #expect(s.maneuver == .right)
        #expect(abs(s.metersToManeuver - 100) < 3)
        #expect(abs(s.metersRemaining - 300) < 3)
        #expect(s.instruction == "Rẽ phải")
        #expect(s.phase == .navigating)
    }

    @Test func jitterAroundTurnNeverStepsBack() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        var maxStep = 0
        for (i, a) in [290.0, 305, 295, 312, 298, 320].enumerated() {
            let s = e.update(Fixtures.fix(along: a, t: Double(i)))!
            #expect(s.stepIndex >= maxStep)
            maxStep = s.stepIndex
        }
        #expect(maxStep == 1)
    }

    @Test func offRouteNeedsSustainedDeviation() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        #expect(e.update(Fixtures.fix(along: 100, east: 60, t: 0))!.phase == .navigating)
        #expect(e.update(Fixtures.fix(along: 105, east: 60, t: 6))!.phase == .offRoute)
    }

    @Test func returningToRouteClearsDeviationTimer() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        _ = e.update(Fixtures.fix(along: 100, east: 60, t: 0))
        _ = e.update(Fixtures.fix(along: 105, t: 3))
        #expect(e.update(Fixtures.fix(along: 110, east: 60, t: 6))!.phase == .navigating)
    }

    @Test func poorAccuracyIgnored() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        #expect(e.update(Fixtures.fix(along: 100, east: 80, t: 0, accuracy: 65)) == nil)
    }

    @Test func rerouteRequestThrottled() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        let flags = (0..<12).map { e.update(Fixtures.fix(along: 100, east: 60, t: Double($0)))!.shouldReroute }
        #expect(flags.filter { $0 }.count == 1)
        #expect(flags[5])
    }

    @Test func arrives() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        #expect(e.update(Fixtures.fix(along: 490, t: 0))!.phase == .arrived)
    }

    @Test func arrivedIsSticky() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        _ = e.update(Fixtures.fix(along: 490, t: 0))
        let s = e.update(Fixtures.fix(along: 470, t: 1))!
        #expect(s.phase == .arrived)
        #expect(s.maneuver == .arrive)
    }

    @Test func finalStepReportsArrive() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        let s = e.update(Fixtures.fix(along: 400, t: 0))!
        #expect(s.stepIndex == 1)
        #expect(s.maneuver == .arrive)
        #expect(abs(s.metersToManeuver - 100) < 3)
    }

    @Test func staleCourseRightAfterCornerIsNotOffRoute() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        _ = e.update(Fixtures.fix(along: 295, t: 0, course: 0))
        // 50 m sau góc rẽ nhưng GPS course vẫn còn hướng Bắc cũ: đoạn Đông bị lọc hướng loại.
        for (i, a) in [350.0, 355, 360, 365].enumerated() {
            let s = e.update(Fixtures.fix(along: a, t: Double(1 + i * 3), course: 350))!
            #expect(s.phase == .navigating)
            #expect(s.stepIndex == 1)
        }
    }

    @Test func gpsGapResyncsProgress() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        _ = e.update(Fixtures.fix(along: 50, t: 0))
        let s = e.update(Fixtures.fix(along: 400, t: 40))!
        #expect(s.phase == .navigating)
        #expect(abs(s.metersRemaining - 100) < 3)
        #expect(s.stepIndex == 1)
    }

    @Test func replaceRouteResetsProgressButKeepsRerouteThrottle() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        let flags = (0...5).map { e.update(Fixtures.fix(along: 100, east: 60, t: Double($0)))!.shouldReroute }
        #expect(flags[5])
        e.replaceRoute(Fixtures.lShapeRoute())
        let first = e.update(Fixtures.fix(along: 100, east: 60, t: 6))!
        #expect(first.phase == .navigating)
        #expect(first.stepIndex == 0)
        let later = e.update(Fixtures.fix(along: 100, east: 60, t: 12))!
        #expect(later.phase == .offRoute)
        #expect(!later.shouldReroute)
        #expect(e.update(Fixtures.fix(along: 100, east: 60, t: 16))!.shouldReroute)
    }
}
