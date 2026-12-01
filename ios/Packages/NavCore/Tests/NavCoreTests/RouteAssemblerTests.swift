import Foundation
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

    private static func lShapeSteps(leadingZero: Bool = false, turn: String = "Rẽ phải") -> [Raw] {
        let legs = lShapeLegs()
        let origin = [legs.north[0]]
        let steps: [Raw] = [
            (legs.north, "Đi về hướng Bắc", 300),
            (legs.east, turn, 200),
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

    private static func turnManeuver(_ instruction: String) -> Maneuver {
        RouteAssembler.assemble(steps: lShapeSteps(turn: instruction), expectedTime: 100).steps[1].maneuver
    }

    /// Hai chặng thẳng hàng Bắc: về hình học không có khúc rẽ nào.
    private static func straightMeets(_ instruction: String) -> Maneuver {
        let points = (0...30).map { Fixtures.offset(north: Double($0) * 10, east: 0) }
        let steps: [Raw] = [(Array(points[0...15]), "Đi về hướng Bắc", 150), (Array(points[15...]), instruction, 150)]
        return RouteAssembler.assemble(steps: steps, expectedTime: 60).steps[1].maneuver
    }

    @Test func englishSideOverridesGeometry() {
        #expect(Self.turnManeuver("Turn left onto Trang Tien") == .left)
        #expect(Self.turnManeuver("TURN RIGHT onto Trang Tien") == .right)
    }

    @Test func vietnameseSideOverridesGeometry() {
        #expect(Self.turnManeuver("Rẽ trái vào Tràng Tiền") == .left)
        #expect(Self.turnManeuver("rẽ trai vao Tràng Tiền") == .left)
    }

    @Test func uTurnUsesInstructionSideOrDefaultsLeft() {
        #expect(Self.turnManeuver("Quay đầu") == .uTurnLeft)
        #expect(Self.turnManeuver("Make a U-turn") == .uTurnLeft)
        #expect(Self.turnManeuver("Make a U-turn to the right") == .uTurnRight)
        #expect(Self.turnManeuver("Quay đầu về bên phải") == .uTurnRight)
    }

    @Test func straightGeometryTakesPlainTurnOfInstructionSide() {
        #expect(Self.straightMeets("Rẽ phải vào Hàng Khay") == .right)
        #expect(Self.straightMeets("Turn left onto Hang Khay") == .left)
    }

    @Test func instructionWithoutSideKeepsGeometry() {
        #expect(Self.turnManeuver("Đi vào vòng xuyến rồi ra lối thứ hai") == .right)
        #expect(Self.turnManeuver("Take the roundabout") == .right)
        #expect(Self.straightMeets("Đi tiếp") == .straight)
    }

    @Test func instructionNamingBothSidesKeepsGeometry() {
        #expect(Self.turnManeuver("Turn left, then right onto Trang Tien") == .right)
    }

    /// Đi Bắc 150 m rồi quay chếch về hướng 130 độ (rẽ gắt phải) 150 m.
    private static func sharpRightMeets(_ instruction: String) -> Maneuver {
        let first = (0...15).map { Fixtures.offset(north: Double($0) * 10, east: 0) }
        let heading = 130.0 * Double.pi / 180
        let second = (1...15).map {
            Fixtures.offset(north: 150 + cos(heading) * Double($0) * 10, east: sin(heading) * Double($0) * 10)
        }
        let steps: [Raw] = [(first, "Đi về hướng Bắc", 150), (Array([first[15]] + second), instruction, 150)]
        return RouteAssembler.assemble(steps: steps, expectedTime: 60).steps[1].maneuver
    }

    @Test func keepPhraseGivesSlightTurnWhateverTheGeometry() {
        #expect(Self.straightMeets("Keep left onto Tran Nhat Duat") == .slightLeft)
        #expect(Self.sharpRightMeets("Keep right onto Tran Quang Khai") == .slightRight)
        #expect(Self.turnManeuver("Bear left onto Hang Khay") == .slightLeft)
        #expect(Self.straightMeets("Giữ bên trái") == .slightLeft)
        #expect(Self.straightMeets("Đi về phía phải vào Trần Quang Khải") == .slightRight)
        #expect(Self.straightMeets("Chếch sang trái") == .slightLeft)
    }

    @Test func sharpGeometryWithPlainTurnWordingStaysSharp() {
        #expect(Self.sharpRightMeets("Turn right onto Trang Tien") == .sharpRight)
        #expect(Self.straightMeets("Turn left onto Hang Khay") == .left)
    }

    @Test func keepWithoutSideKeepsGeometry() {
        #expect(Self.turnManeuver("Keep going on Hang Khay") == .right)
    }
}
