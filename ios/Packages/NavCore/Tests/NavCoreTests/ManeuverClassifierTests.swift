import Testing
import NavCore

@Suite struct ManeuverClassifierTests {
    @Test(arguments: [(0.0, Maneuver.straight), (19, .straight), (35, .slightRight), (90, .right),
                      (125, .sharpRight), (170, .uTurnRight), (-35, .slightLeft), (-90, .left),
                      (-125, .sharpLeft), (-170, .uTurnLeft)])
    func classifyBuckets(angle: Double, expected: Maneuver) {
        #expect(ManeuverClassifier.classify(turnAngle: angle) == expected)
    }

    @Test(arguments: [(19.9, Maneuver.straight), (20, .slightRight), (59.9, .slightRight), (60, .right),
                      (109.9, .right), (110, .sharpRight), (149.9, .sharpRight), (150, .uTurnRight),
                      (180, .uTurnRight), (-20, .slightLeft), (-60, .left), (-110, .sharpLeft),
                      (-150, .uTurnLeft), (-180, .uTurnLeft)])
    func classifyBoundaries(angle: Double, expected: Maneuver) {
        #expect(ManeuverClassifier.classify(turnAngle: angle) == expected)
    }

    @Test func turnAngleOfLShapeIsRight() {
        let r = Fixtures.lShapeRoute()
        #expect(abs(ManeuverClassifier.turnAngle(points: r.points, at: r.steps[1].startIndex) - 90) < 5)
    }

    @Test func mirroredLShapeIsLeft() {
        let r = Fixtures.lShapeRoute()
        let corner = r.steps[1].startIndex
        let mirrored = r.points.map { Coordinate(lat: $0.lat, lon: 2 * Fixtures.origin.lon - $0.lon) }
        let angle = ManeuverClassifier.turnAngle(points: mirrored, at: corner)
        #expect(abs(angle + 90) < 5)
        #expect(ManeuverClassifier.classify(turnAngle: angle) == .left)
    }

    @Test func straightPointInsideLegHasNoTurn() {
        let r = Fixtures.lShapeRoute()
        #expect(abs(ManeuverClassifier.turnAngle(points: r.points, at: 10)) < 1)
    }

    @Test func lookaroundAbsorbsGpsJitterNearCorner() {
        // Một điểm lệch 1 m ngay trước góc: hướng vào tính theo điểm kề sẽ méo, tính theo 20 m thì không.
        let corner = Fixtures.offset(north: 300, east: 0)
        let points = [
            Fixtures.offset(north: 0, east: 0),
            Fixtures.offset(north: 280, east: 0),
            Fixtures.offset(north: 299, east: 1),
            corner,
            Fixtures.offset(north: 300, east: 10),
            Fixtures.offset(north: 300, east: 30),
        ]
        let smoothed = ManeuverClassifier.turnAngle(points: points, at: 3)
        let naive = ManeuverClassifier.turnAngle(points: points, at: 3, lookaround: 1)
        #expect(abs(smoothed - 90) < 15)
        #expect(naive > 120)
    }

    @Test func routeEndsHaveNoTurnAngle() {
        let r = Fixtures.lShapeRoute()
        #expect(ManeuverClassifier.turnAngle(points: r.points, at: 0) == 0)
        #expect(ManeuverClassifier.turnAngle(points: r.points, at: r.points.count - 1) == 0)
    }

    @Test func outOfRangeIndexHasNoTurnAngle() {
        let r = Fixtures.lShapeRoute()
        #expect(ManeuverClassifier.turnAngle(points: r.points, at: -1) == 0)
        #expect(ManeuverClassifier.turnAngle(points: r.points, at: r.points.count) == 0)
    }

    @Test func lShapeStepsMatchFixtureContract() {
        let r = Fixtures.lShapeRoute()
        #expect(r.steps.map(\.maneuver) == [.straight, .right, .arrive])
        #expect(r.steps[0].startIndex == 0)
        #expect(r.steps[2].startIndex == r.points.count - 1)
        #expect(abs(distance(r.points[0], r.points[r.points.count - 1]) - 360.6) < 2)
    }

    @Test func maneuverRawValuesAreArrowCodes() {
        #expect(Maneuver.sharpLeft.rawValue == "HL")
        #expect(Maneuver.arrive.rawValue == "END")
    }
}
