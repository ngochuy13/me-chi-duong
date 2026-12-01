import Testing
import NavCore

/// Bước cuối của MapKit: bước đến nơi dài 0 m và bước "đích ở bên phải" có quãng đường.
@Suite struct RouteAssemblerArrivalTests {
    @Test func zeroDistanceMapKitArrivalBecomesTheArriveStep() {
        let arrival = RawStep(points: [Fixtures.lShapeEnd], instruction: "Arrive at Hanoi Opera House", distance: 0)
        let route = RouteAssembler.assemble(steps: Fixtures.lShapeSteps() + [arrival], expectedTime: 100)
        #expect(route.steps.map(\.maneuver) == [.straight, .right, .arrive])
        #expect(route.steps.last?.instruction == "Arrive at Hanoi Opera House")
        #expect(route.steps.last?.startIndex == route.points.count - 1)
    }

    @Test(arguments: ["The destination is on your right", "Điểm đến ở bên phải", "Đích ở bên phải"])
    func destinationStepWithDistanceIsSilentStraight(note: String) {
        let route = RouteAssembler.assemble(steps: Fixtures.lShapeSteps() + [Fixtures.destinationLeg(note)], expectedTime: 100)
        #expect(route.steps.map(\.maneuver) == [.straight, .right, .straight, .arrive])
        #expect(route.steps.map(\.isSilent) == [false, false, true, false])
        #expect(route.steps.last?.instruction == note)
        #expect(route.steps.last?.startIndex == route.points.count - 1)
        #expect(route.distance == 530)
    }

    @Test func destinationNoteWinsOverZeroDistanceArrivalText() {
        let note = "The destination is on your right"
        let arrival = RawStep(points: [Fixtures.destinationLeg(note).points.last!], instruction: "Arrive", distance: 0)
        let steps = Fixtures.lShapeSteps() + [Fixtures.destinationLeg(note), arrival]
        let route = RouteAssembler.assemble(steps: steps, expectedTime: 100)
        #expect(route.steps.map(\.maneuver) == [.straight, .right, .straight, .arrive])
        #expect(route.steps.last?.instruction == note)
    }

    @Test func zeroDistanceDestinationNoteStaysOnTheArriveStep() {
        let arrival = RawStep(points: [Fixtures.lShapeEnd], instruction: "Đích ở bên phải", distance: 0)
        let route = RouteAssembler.assemble(steps: Fixtures.lShapeSteps() + [arrival], expectedTime: 100)
        #expect(route.steps.map(\.maneuver) == [.straight, .right, .arrive])
        #expect(route.steps.last?.instruction == "Đích ở bên phải")
    }

    /// Phố Dịch Vọng (Cầu Giấy) MapKit tiếng Anh viết không dấu: bỏ dấu thì "dich" trùng "đích".
    @Test func streetNamedDichVongIsNotTheDestination() {
        let route = RouteAssembler.assemble(steps: Fixtures.lShapeSteps(turn: "Turn right onto Dich Vong"), expectedTime: 100)
        #expect(route.steps[1].maneuver == .right)
        #expect(!route.steps[1].isSilent)
        #expect(route.steps.last?.instruction == RouteAssembler.arrivalInstruction)
    }

    @Test func destinationWordBeforeTheLastLegIsIgnored() {
        let steps = Fixtures.lShapeSteps(first: "Head toward destination", turn: "Rẽ phải")
        let route = RouteAssembler.assemble(steps: steps, expectedTime: 100)
        #expect(!route.steps[0].isSilent)
        #expect(route.steps.last?.instruction == RouteAssembler.arrivalInstruction)
    }
}
