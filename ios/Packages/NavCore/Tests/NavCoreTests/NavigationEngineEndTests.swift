import Foundation
import Testing
import NavCore

/// Bắt đầu và kết thúc chuyến: bám từ điểm xuất phát, đến nơi theo bán kính, không tính lại đường sát đích.
struct NavigationEngineEndTests {
    /// Fix đầu tiên lệch về phía dải phân cách, gần làn chiều về hơn làn chiều đi.
    private static let nearMedianFix = Fixtures.fix(at: Fixtures.offset(north: 8, east: -6), t: 0)

    @Test func firstFixNearMedianDoesNotArriveWhenDestinationIsBehindStart() {
        var e = NavigationEngine(route: Fixtures.medianUTurnRoute(pastStart: 10))
        let s = e.update(Self.nearMedianFix)!
        #expect(s.phase == .navigating)
        #expect(s.stepIndex == 0)
    }

    @Test func firstFixNearMedianKeepsUTurnAhead() {
        var e = NavigationEngine(route: Fixtures.medianUTurnRoute(pastStart: 100))
        #expect(e.update(Self.nearMedianFix)!.stepIndex == 0)
        let s = e.update(Fixtures.fix(at: Fixtures.offset(north: 150, east: 0), t: 20, course: 0))!
        #expect(s.stepIndex == 0)
        #expect(s.maneuver == .uTurnLeft)
        #expect(abs(s.metersToManeuver - 50) < 3)
    }

    @Test func replaceRouteStartsProgressAtTheNewStart() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        _ = e.update(Fixtures.fix(along: 250, t: 0))
        e.replaceRoute(Fixtures.medianUTurnRoute(pastStart: 10))
        let s = e.update(Fixtures.fix(at: Fixtures.offset(north: 8, east: -6), t: 1))!
        #expect(s.phase == .navigating)
        #expect(s.stepIndex == 0)
    }

    @Test func globalResyncUsesHeading() {
        let route = Fixtures.outAndBackRoute()
        var e = NavigationEngine(route: route)
        _ = e.update(Fixtures.fix(along: 20, t: 0, course: 0, route: route))
        // Mất GPS lâu, mẫu kế đã ở chiều về (quá cửa sổ bám): chỉ hướng Nam mới chọn đúng chiều.
        let s = e.update(Fixtures.fix(along: 380, t: 60, course: 180, route: route))!
        #expect(s.stepIndex == 1)
        #expect(abs(s.metersRemaining - 220) < 3)
    }

    @Test func arrivesWithinRadiusWhenStoppingShort() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        #expect(e.update(Fixtures.fix(along: 455, t: 0))!.phase == .arrived)
    }

    @Test func arrivesWithinRadiusWhenDestinationIsOffTheRoad() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        #expect(e.update(Fixtures.fix(along: 430, t: 0))!.phase == .navigating)
        // 45 m phía Bắc điểm cuối: quá ngưỡng lệch đường nhưng trong bán kính đến nơi.
        let s = e.update(Fixtures.fix(at: Fixtures.offset(north: 345, east: 200), t: 5))!
        #expect(s.phase == .arrived)
    }

    @Test func arrivedStateAlwaysShowsArriveAndFinalInstruction() {
        let route = Fixtures.lShapeWithDestinationNote()
        var e = NavigationEngine(route: route)
        let s = e.update(Fixtures.fix(along: 455, t: 0, route: route))!
        #expect(s.phase == .arrived)
        #expect(s.maneuver == .arrive)
        #expect(s.instruction == "The destination is on your right")
        #expect(!s.isSilent)
    }

    @Test func silentNextStepIsFlagged() {
        let route = Fixtures.lShapeWithDestinationNote()
        var e = NavigationEngine(route: route)
        let s = e.update(Fixtures.fix(along: 400, t: 0, route: route))!
        #expect(s.maneuver == .straight)
        #expect(s.isSilent)
    }

    @Test func noRerouteNearTheEnd() {
        var e = NavigationEngine(route: Fixtures.lShapeRoute())
        // 60 m lệch khỏi chặng Đông, còn ~80 m tới đích theo lộ trình, ~100 m đường chim bay.
        let off = Fixtures.offset(north: 360, east: 120)
        let states = (0...11).map { e.update(Fixtures.fix(at: off, t: Double($0)))! }
        #expect(states.last?.phase == .offRoute)
        #expect(states.allSatisfy { !$0.shouldReroute })
    }

    @Test func endConstantsMatchRuling() {
        #expect(NavConfig.default.arriveRadiusMeters == 50)
        #expect(NavConfig.default.noRerouteNearEndMeters == 150)
        #expect(NavConfig.default.minSpeedForCourse == 2)
    }
}
