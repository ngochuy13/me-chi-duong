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
        // Fix đầu tiên (không có previous) vốn mơ hồ giữa hai chiều, nên dựng sẵn vị trí đã bám ở chiều về.
        let prev = Snap(segmentIndex: 48, distanceAlong: 480, crossTrack: 0)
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
        #expect(abs(s.distanceAlong - 100) < 3)
    }

    @Test(arguments: [10.0, 13.0, 15.0])
    func walkingAcrossUTurnNeverMovesBackward(step: Double) {
        let r = Fixtures.outAndBackRoute()
        let p = RouteProgress(route: r)
        var snap = p.snap(Fixtures.offset(r, along: 270, east: 0), heading: 0, after: nil)
        var along = 270.0
        while along < 400 {
            along = min(along + step, 400)
            let heading: Double = along <= 300 ? 0 : 180
            let next = p.snap(Fixtures.offset(r, along: along, east: 0), heading: heading, after: snap)
            #expect(next.distanceAlong >= snap.distanceAlong - 0.001)
            snap = next
        }
        #expect(abs(snap.distanceAlong - 400) < 3)
    }

    @Test func headingPicksReturnLegAtTurnaround() {
        let r = Fixtures.outAndBackRoute()
        let p = RouteProgress(route: r)
        let prev = p.snap(Fixtures.offset(r, along: 290, east: 0), heading: 0, after: nil)
        let s = p.snap(Fixtures.offset(r, along: 320, east: 0), heading: 180, after: prev)
        #expect(abs(s.distanceAlong - 320) < 3)
    }

    @Test func backwardJitterOnOverlappingLegsStaysOnSameLeg() {
        let r = Fixtures.outAndBackRoute()
        let p = RouteProgress(route: r)
        let prev = Snap(segmentIndex: 25, distanceAlong: 250, crossTrack: 0)
        let s = p.snap(Fixtures.offset(r, along: 249, east: 0), after: prev)
        #expect(abs(s.distanceAlong - 249) < 1)
    }

    @Test func backwardJitterWithHeadingStaysOnSameLeg() {
        let r = Fixtures.outAndBackRoute()
        let p = RouteProgress(route: r)
        let prev = Snap(segmentIndex: 25, distanceAlong: 250, crossTrack: 0)
        let s = p.snap(Fixtures.offset(r, along: 249, east: 0), heading: 0, after: prev)
        #expect(abs(s.distanceAlong - 249) < 1)
    }

    @Test func headingMatchingNoSegmentStillSnaps() {
        // Hướng Tây Nam lệch > 90 độ với cả chặng Bắc lẫn chặng Đông: bộ lọc loại hết nên phải giữ lại tất cả.
        let r = Fixtures.lShapeRoute()
        let s = RouteProgress(route: r).snap(Fixtures.offset(r, along: 100, east: 0), heading: 225, after: nil)
        #expect(abs(s.distanceAlong - 100) < 3)
        #expect(s.crossTrack < 1)
    }

    @Test func constantsMatchRuling() {
        #expect(RouteProgress.defaultWindow == 150)
        #expect(RouteProgress.backwardTolerance == 20)
        #expect(RouteProgress.tieTolerance == 0.5)
        #expect(RouteProgress.maxHeadingDelta == 90)
    }
}
