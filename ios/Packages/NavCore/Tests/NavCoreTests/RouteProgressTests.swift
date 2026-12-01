import Testing
import NavCore

@Suite struct RouteProgressTests {
    @Test func cumulativeMatchesPointsAndLength() {
        let route = Fixtures.lShapeRoute()
        let p = RouteProgress(route: route)
        #expect(p.cumulative.count == route.points.count)
        #expect(p.cumulative[0] == 0)
        #expect(abs(p.cumulative[route.steps[1].startIndex] - 300) < 1)
        #expect(abs(p.cumulative[route.points.count - 1] - 500) < 1)
    }

    @Test func snapMidFirstLeg() {
        let p = RouteProgress(route: Fixtures.lShapeRoute())
        let s = p.snap(Fixtures.offset(Fixtures.lShapeRoute(), along: 150, east: 8), after: nil)
        #expect(abs(s.distanceAlong - 150) < 3)
        #expect(abs(s.crossTrack - 8) < 1)
    }

    @Test func snapOntoSecondLeg() {
        let r = Fixtures.lShapeRoute()
        let s = RouteProgress(route: r).snap(Fixtures.offset(r, along: 405, east: 0), after: nil)
        #expect(abs(s.distanceAlong - 405) < 1)
        #expect(s.crossTrack < 1)
        #expect(s.segmentIndex == 40)
    }

    @Test func snapExactlyOnVertex() {
        let r = Fixtures.lShapeRoute()
        let s = RouteProgress(route: r).snap(r.points[10], after: nil)
        #expect(abs(s.distanceAlong - 100) < 0.5)
        #expect(s.crossTrack < 0.5)
    }

    @Test func pointBeyondRouteEndClampsToEnd() {
        let r = Fixtures.lShapeRoute()
        let p = RouteProgress(route: r)
        let s = p.snap(Fixtures.offset(north: 300, east: 230), after: nil)
        #expect(abs(s.distanceAlong - p.cumulative[r.points.count - 1]) < 0.5)
        #expect(abs(s.crossTrack - 30) < 1)
    }

    @Test func outAndBackDoesNotJumpToReturnLeg() {
        let r = Fixtures.outAndBackRoute()
        let p = RouteProgress(route: r)
        let prev = p.snap(Fixtures.offset(r, along: 80, east: 0), after: nil)
        let s = p.snap(Fixtures.offset(r, along: 100, east: 0), after: prev)
        #expect(abs(s.distanceAlong - 100) < 3)
    }

    @Test func outAndBackFollowsReturnLegWhenProgressIsThere() {
        let r = Fixtures.outAndBackRoute()
        let p = RouteProgress(route: r)
        let prev = p.snap(Fixtures.offset(r, along: 480, east: 0), after: nil)
        let s = p.snap(Fixtures.offset(r, along: 500, east: 0), after: prev)
        #expect(abs(s.distanceAlong - 500) < 3)
    }

    @Test func smallBackwardMovementIsTolerated() {
        let r = Fixtures.lShapeRoute()
        let p = RouteProgress(route: r)
        let prev = p.snap(Fixtures.offset(r, along: 100, east: 0), after: nil)
        let s = p.snap(Fixtures.offset(r, along: 90, east: 0), after: prev)
        #expect(abs(s.distanceAlong - 90) < 1)
    }

    @Test func windowBoundsHowFarAheadItLooks() {
        let r = Fixtures.outAndBackRoute()
        let p = RouteProgress(route: r)
        let prev = p.snap(Fixtures.offset(r, along: 10, east: 0), after: nil)
        // 500 m trên chiều về trùng vị trí 100 m, nhưng nằm ngoài cửa sổ nên không được chọn.
        let s = p.snap(Fixtures.offset(r, along: 500, east: 0), after: prev)
        #expect(s.distanceAlong < 10 + RouteProgress.defaultWindow + 1)
    }

    @Test func constantsMatchRuling() {
        #expect(RouteProgress.defaultWindow == 150)
        #expect(RouteProgress.backwardTolerance == 20)
    }
}
