import Testing
import NavCore

@Suite struct NotifyPolicyTests {
    @Test func firesEachThresholdOnce() {
        var p = NotifyPolicy()
        let fired = [320.0, 290, 280, 95, 90, 25, 20].compactMap { p.evaluate(Fixtures.state(step: 0, toTurn: $0)) }
        #expect(fired.map(\.threshold) == [300, 100, 30])
    }

    @Test func shortStepFiresOnlySmallestApplicable() {
        var p = NotifyPolicy()
        _ = p.evaluate(Fixtures.state(step: 0, toTurn: 10))
        let a = p.evaluate(Fixtures.state(step: 1, toTurn: 22))
        #expect(a?.threshold == 30)
        #expect(a?.title == "→ Ngay bây giờ")
    }

    @Test func jitterDoesNotRefire() {
        var p = NotifyPolicy()
        let fired = [95.0, 105, 96, 104].compactMap { p.evaluate(Fixtures.state(step: 0, toTurn: $0)) }
        #expect(fired.count == 1)
    }

    @Test func titleRoundsToNearestTen() {
        var p = NotifyPolicy()
        #expect(p.evaluate(Fixtures.state(step: 0, toTurn: 287))?.title == "→ 290 m")
        var q = NotifyPolicy()
        #expect(q.evaluate(Fixtures.state(step: 0, toTurn: 295))?.title == "→ 300 m")
        var r = NotifyPolicy()
        #expect(r.evaluate(Fixtures.state(step: 0, toTurn: 284))?.title == "→ 280 m")
    }

    @Test func alertCarriesStepInstructionAndThreshold() {
        var p = NotifyPolicy()
        let a = p.evaluate(Fixtures.state(step: 3, toTurn: 98))
        #expect(a == Alert(stepIndex: 3, threshold: 100, title: "→ 100 m", body: "Rẽ phải"))
    }

    @Test func eachStepHasItsOwnThresholds() {
        var p = NotifyPolicy()
        let fired = [
            Fixtures.state(step: 0, toTurn: 90),
            Fixtures.state(step: 1, toTurn: 90),
            Fixtures.state(step: 1, toTurn: 80),
        ].compactMap { p.evaluate($0) }
        #expect(fired.map(\.stepIndex) == [0, 1])
    }

    @Test func offRouteReturnsNilAndMarksNothing() {
        var p = NotifyPolicy()
        var off = Fixtures.state(step: 0, toTurn: 90)
        off.phase = .offRoute
        #expect(p.evaluate(off) == nil)
        #expect(p.evaluate(Fixtures.state(step: 0, toTurn: 90))?.threshold == 100)
    }

    @Test func arrivalFiresOnce() {
        var p = NotifyPolicy()
        var s = Fixtures.state(step: 2, toTurn: 0)
        s.phase = .arrived
        s.maneuver = .arrive
        let a = p.evaluate(s)
        #expect(a == Alert(stepIndex: 2, threshold: 0, title: "⚑ Đã đến nơi", body: ""))
        #expect(p.evaluate(s) == nil)
    }

    @Test func customThresholdsUnorderedUseSmallestForImmediate() {
        var config = NavConfig()
        config.alertThresholds = [50, 200, 20]
        var p = NotifyPolicy(config: config)
        let a = p.evaluate(Fixtures.state(step: 0, toTurn: 15))
        #expect(a?.threshold == 20)
        #expect(a?.title == "→ Ngay bây giờ")
    }

    @Test func primedFirstStateMarksPassedThresholdsSilently() {
        var p = NotifyPolicy(primed: true)
        #expect(p.evaluate(Fixtures.state(step: 0, toTurn: 240)) == nil)
        #expect(p.evaluate(Fixtures.state(step: 0, toTurn: 230)) == nil)
        #expect(p.evaluate(Fixtures.state(step: 0, toTurn: 95))?.threshold == 100)
    }

    @Test func primedFirstStateWithinSmallestThresholdStillFires() {
        var p = NotifyPolicy(primed: true)
        let a = p.evaluate(Fixtures.state(step: 0, toTurn: 20))
        #expect(a?.threshold == 30)
        #expect(a?.title == "→ Ngay bây giờ")
    }

    @Test func primedOnlyAffectsTheFirstNavigatingState() {
        var p = NotifyPolicy(primed: true)
        var off = Fixtures.state(step: 0, toTurn: 240)
        off.phase = .offRoute
        #expect(p.evaluate(off) == nil)
        #expect(p.evaluate(Fixtures.state(step: 0, toTurn: 240)) == nil)
        #expect(p.evaluate(Fixtures.state(step: 1, toTurn: 290))?.threshold == 300)
    }

    @Test func glyphsFollowCaseOrder() {
        let all: [Maneuver] = [
            .straight, .slightLeft, .left, .sharpLeft, .uTurnLeft,
            .slightRight, .right, .sharpRight, .uTurnRight, .arrive,
        ]
        #expect(all.map(\.glyph) == ["↑", "↖", "←", "↙", "↶", "↗", "→", "↘", "↷", "⚑"])
    }
}
