import Foundation
import Testing
import NavCore

@Suite struct RouteAssemblerTests {
    @Test func joinDropsDuplicatePointAtEachJoin() {
        let legs = Fixtures.lShapeLegs()
        let route = RouteAssembler.assemble(steps: Fixtures.lShapeSteps(), expectedTime: 100)
        #expect(route.points.count == legs.north.count + legs.east.count - 1)
        #expect(route.points == Fixtures.lShapeRoute().points)
    }

    @Test func startIndexPointsAtEachStepFirstPoint() {
        let legs = Fixtures.lShapeLegs()
        let route = RouteAssembler.assemble(steps: Fixtures.lShapeSteps(), expectedTime: 100)
        #expect(route.steps.map(\.startIndex) == [0, legs.north.count - 1, route.points.count - 1])
    }

    @Test func leadingZeroDistanceStepIsDropped() {
        let route = RouteAssembler.assemble(steps: Fixtures.lShapeSteps(leadingZero: true), expectedTime: 100)
        #expect(route.steps.map(\.instruction) == ["Đi về hướng Bắc", "Rẽ phải", "Đến nơi"])
        #expect(route.points == Fixtures.lShapeRoute().points)
    }

    @Test func lShapeGetsStraightRightArrive() {
        let route = RouteAssembler.assemble(steps: Fixtures.lShapeSteps(), expectedTime: 100)
        #expect(route.steps.map(\.maneuver) == [.straight, .right, .arrive])
    }

    @Test func firstStepTakesItsSideFromTheInstruction() {
        let route = RouteAssembler.assemble(steps: Fixtures.lShapeSteps(first: "Turn right onto Dong Xuan"), expectedTime: 100)
        #expect(route.steps[0].maneuver == .right)
    }

    @Test func highwayFlagIsCarried() {
        #expect(RouteAssembler.assemble(steps: Fixtures.lShapeSteps(), expectedTime: 100, hasHighways: true).hasHighways)
        #expect(!RouteAssembler.assemble(steps: Fixtures.lShapeSteps(), expectedTime: 100).hasHighways)
        #expect(RouteAssembler.assemble(steps: [], expectedTime: 0, hasHighways: true).hasHighways)
    }

    @Test func totalsComeFromSteps() {
        let route = RouteAssembler.assemble(steps: Fixtures.lShapeSteps(), expectedTime: 123)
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
        let steps = [RawStep(points: [Fixtures.origin], instruction: "", distance: 0)]
        let route = RouteAssembler.assemble(steps: steps, expectedTime: 0)
        #expect(route.points.isEmpty)
        #expect(route.steps.isEmpty)
    }

    private static func turnManeuver(_ instruction: String) -> Maneuver {
        RouteAssembler.assemble(steps: Fixtures.lShapeSteps(turn: instruction), expectedTime: 100).steps[1].maneuver
    }

    /// Hai chặng thẳng hàng Bắc: về hình học không có khúc rẽ nào.
    private static func straightMeets(_ instruction: String) -> Maneuver {
        let points = (0...30).map { Fixtures.offset(north: Double($0) * 10, east: 0) }
        let steps = [
            RawStep(points: Array(points[0...15]), instruction: "Đi về hướng Bắc", distance: 150),
            RawStep(points: Array(points[15...]), instruction: instruction, distance: 150),
        ]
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
        let steps = [
            RawStep(points: first, instruction: "Đi về hướng Bắc", distance: 150),
            RawStep(points: [first[15]] + second, instruction: instruction, distance: 150),
        ]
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
