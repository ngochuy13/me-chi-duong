import Foundation

/// Ghép các bước thô của MapKit (mỗi bước một polyline riêng) thành một `Route` liền mạch.
public enum RouteAssembler {
    public static let arrivalInstruction = "Đến nơi"

    public static func assemble(
        steps: [RawStep],
        expectedTime: TimeInterval,
        hasHighways: Bool = false
    ) -> Route {
        // MapKit hay mở đầu bằng một bước rỗng (distance 0) chỉ để đánh dấu vị trí xuất phát.
        let real = Array(steps.drop(while: { $0.distance == 0 }))
        guard !real.isEmpty else {
            return Route(points: [], steps: [], distance: 0, expectedTime: expectedTime, hasHighways: hasHighways)
        }

        var points: [Coordinate] = []
        var starts: [Int] = []
        for step in real {
            starts.append(max(points.count - 1, 0))
            append(step.points, to: &points)
        }

        // Bước cuối dài 0 m là bước "đến nơi" của MapKit: thay bằng bước `.arrive` mang lời của nó.
        let mapKitArrival = real.last?.distance == 0 ? real.last : nil
        let legs = mapKitArrival == nil ? real : Array(real.dropLast())
        var routeSteps = legs.enumerated().map { offset, raw in
            RouteStep(
                startIndex: starts[offset],
                instruction: raw.instruction,
                distance: raw.distance,
                maneuver: maneuver(points: points, at: starts[offset], instruction: raw.instruction)
            )
        }
        let note = silenceDestinationNote(in: &routeSteps)
        routeSteps.append(RouteStep(
            startIndex: max(points.count - 1, 0),
            instruction: note ?? mapKitArrival?.instruction ?? arrivalInstruction,
            distance: 0,
            maneuver: .arrive
        ))
        return Route(
            points: points, steps: routeSteps,
            distance: real.reduce(0) { $0 + $1.distance }, expectedTime: expectedTime, hasHighways: hasHighways
        )
    }

    /// Chặng cuối "The destination is on your right" (có quãng đường) không phải khúc rẽ: đi thẳng, im lặng, và trả lời
    /// của nó để bước đến nơi nói đúng bên. Chỉ xét chặng cuối: giữa đường chữ "destination" không mang nghĩa đích.
    private static func silenceDestinationNote(in steps: inout [RouteStep]) -> String? {
        guard let last = steps.indices.last, InstructionSide.namesDestination(steps[last].instruction) else { return nil }
        steps[last].maneuver = .straight
        steps[last].isSilent = true
        return steps[last].instruction
    }

    /// Nối `new` vào `points`, bỏ điểm đầu nếu trùng điểm cuối hiện có (chỗ nối giữa hai bước).
    private static func append(_ new: [Coordinate], to points: inout [Coordinate]) {
        let tail = new.first == points.last ? Array(new.dropFirst()) : new
        points.append(contentsOf: tail)
    }

    /// Bước đầu không có đoạn vào nên hình học coi là đi thẳng; bên rẽ vẫn lấy theo lời ("Turn right onto Dong Xuan").
    private static func maneuver(points: [Coordinate], at index: Int, instruction: String) -> Maneuver {
        let geometric = ManeuverClassifier.classify(turnAngle: ManeuverClassifier.turnAngle(points: points, at: index))
        return InstructionSide.reconcile(geometric, instruction: instruction)
    }
}
