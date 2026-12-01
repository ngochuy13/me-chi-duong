import Foundation

/// Ghép các bước thô của MapKit (mỗi bước một polyline riêng) thành một `Route` liền mạch.
public enum RouteAssembler {
    public static let arrivalInstruction = "Đến nơi"

    public static func assemble(
        steps: [(points: [Coordinate], instruction: String, distance: Double)],
        expectedTime: TimeInterval
    ) -> Route {
        // MapKit hay mở đầu bằng một bước rỗng (distance 0) chỉ để đánh dấu vị trí xuất phát.
        let real = Array(steps.drop(while: { $0.distance == 0 }))
        guard !real.isEmpty else {
            return Route(points: [], steps: [], distance: 0, expectedTime: expectedTime)
        }

        var points: [Coordinate] = []
        var starts: [Int] = []
        for step in real {
            starts.append(max(points.count - 1, 0))
            append(step.points, to: &points)
        }

        let lastIsArrival = real.last?.distance == 0
        var routeSteps = real.enumerated().map { offset, raw in
            RouteStep(
                startIndex: starts[offset],
                instruction: raw.instruction,
                distance: raw.distance,
                maneuver: offset == 0 ? .straight : maneuver(points: points, at: starts[offset], instruction: raw.instruction)
            )
        }
        if lastIsArrival {
            routeSteps[routeSteps.count - 1].startIndex = max(points.count - 1, 0)
            routeSteps[routeSteps.count - 1].maneuver = .arrive
        } else {
            routeSteps.append(RouteStep(
                startIndex: max(points.count - 1, 0), instruction: arrivalInstruction, distance: 0, maneuver: .arrive
            ))
        }
        return Route(
            points: points, steps: routeSteps,
            distance: real.reduce(0) { $0 + $1.distance }, expectedTime: expectedTime
        )
    }

    /// Nối `new` vào `points`, bỏ điểm đầu nếu trùng điểm cuối hiện có (chỗ nối giữa hai bước).
    private static func append(_ new: [Coordinate], to points: inout [Coordinate]) {
        let tail = new.first == points.last ? Array(new.dropFirst()) : new
        points.append(contentsOf: tail)
    }

    private static func maneuver(points: [Coordinate], at index: Int, instruction: String) -> Maneuver {
        let geometric = ManeuverClassifier.classify(turnAngle: ManeuverClassifier.turnAngle(points: points, at: index))
        return InstructionSide.reconcile(geometric, instruction: instruction)
    }
}
