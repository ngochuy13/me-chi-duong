import Testing
import NavCore

@Suite struct RouteAssemblerTests {
    private typealias Raw = (points: [Coordinate], instruction: String, distance: Double)

    /// Hai chặng của L-shape: Bắc 300 m rồi Đông 200 m; chặng sau bắt đầu đúng tại điểm cuối chặng trước.
    private static func lShapeLegs() -> (north: [Coordinate], east: [Coordinate]) {
        let route = Fixtures.lShapeRoute()
        let corner = route.steps[1].startIndex
        return (Array(route.points[0...corner]), Array(route.points[corner...]))
    }

    private static func lShapeSteps(leadingZero: Bool = false) -> [Raw] {
        let legs = lShapeLegs()
        let origin = [legs.north[0]]
        let steps: [Raw] = [
            (legs.north, "Đi về hướng Bắc", 300),
            (legs.east, "Rẽ phải", 200),
        ]
        return leadingZero ? [(origin, "", 0)] + steps : steps
    }

    @Test func joinDropsDuplicatePointAtEachJoin() {
        let legs = Self.lShapeLegs()
        let route = RouteAssembler.assemble(steps: Self.lShapeSteps(), expectedTime: 100)
        #expect(route.points.count == legs.north.count + legs.east.count - 1)
        #expect(route.points == Fixtures.lShapeRoute().points)
    }

    @Test func startIndexPointsAtEachStepFirstPoint() {
        let legs = Self.lShapeLegs()
        let route = RouteAssembler.assemble(steps: Self.lShapeSteps(), expectedTime: 100)
        #expect(route.steps.map(\.startIndex) == [0, legs.north.count - 1, route.points.count - 1])
    }

    @Test func leadingZeroDistanceStepIsDropped() {
        let route = RouteAssembler.assemble(steps: Self.lShapeSteps(leadingZero: true), expectedTime: 100)
        #expect(route.steps.map(\.instruction) == ["Đi về hướng Bắc", "Rẽ phải", "Đến nơi"])
        #expect(route.points == Fixtures.lShapeRoute().points)
    }

    @Test func lShapeGetsStraightRightArrive() {
        let route = RouteAssembler.assemble(steps: Self.lShapeSteps(), expectedTime: 100)
        #expect(route.steps.map(\.maneuver) == [.straight, .right, .arrive])
    }

    @Test func mapKitArriveStepBecomesFinalArriveStep() {
        let legs = Self.lShapeLegs()
        let end = legs.east[legs.east.count - 1]
        let steps = Self.lShapeSteps() + [([end], "Đích ở bên phải", 0)]
        let route = RouteAssembler.assemble(steps: steps, expectedTime: 100)
        #expect(route.steps.map(\.maneuver) == [.straight, .right, .arrive])
        #expect(route.steps.last?.instruction == "Đích ở bên phải")
        #expect(route.steps.last?.startIndex == route.points.count - 1)
    }

    @Test func totalsComeFromSteps() {
        let route = RouteAssembler.assemble(steps: Self.lShapeSteps(), expectedTime: 123)
        #expect(route.distance == 500)
        #expect(route.expectedTime == 123)
        #expect(route.steps.map(\.distance) == [300, 200, 0])
    }

    @Test func emptyInputGivesEmptyRoute() {
        let route = RouteAssembler.assemble(steps: [], expectedTime: 0)
        #expect(route.points.isEmpty)
        #expect(route.steps.isEmpty)
        #expect(route.distance == 0)
    }

    @Test func onlyZeroDistanceStepsGiveEmptyRoute() {
        let route = RouteAssembler.assemble(steps: [([Fixtures.origin], "", 0)], expectedTime: 0)
        #expect(route.points.isEmpty)
        #expect(route.steps.isEmpty)
    }
}
