import Testing
import NavCore

// hai điểm cách ~385 m theo hướng Đông–Tây
@Test func distanceKnownPair() {
    let a = Coordinate(lat: 21.0287, lon: 105.8524)
    let b = Coordinate(lat: 21.0288, lon: 105.8487)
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
    #expect(abs(p.y - 111.2) < 1)
    #expect(abs(p.x - 103.8) < 1)
}

@Test func roundedToTenMetersRoundsHalfUp() {
    #expect(roundedToTenMeters(284) == 280)
    #expect(roundedToTenMeters(285) == 290)
    #expect(roundedToTenMeters(4) == 0)
}
