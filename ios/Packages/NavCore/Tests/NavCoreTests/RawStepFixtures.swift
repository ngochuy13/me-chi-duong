import NavCore

/// Bước thô kiểu MapKit dựng từ L-shape, dùng chung cho các test của `RouteAssembler`.
extension Fixtures {
    /// Hai chặng của L-shape: Bắc 300 m rồi Đông 200 m; chặng sau bắt đầu đúng tại điểm cuối chặng trước.
    static func lShapeLegs() -> (north: [Coordinate], east: [Coordinate]) {
        let route = lShapeRoute()
        let corner = route.steps[1].startIndex
        return (Array(route.points[0...corner]), Array(route.points[corner...]))
    }

    static func lShapeSteps(
        leadingZero: Bool = false, first: String = "Đi về hướng Bắc", turn: String = "Rẽ phải"
    ) -> [RawStep] {
        let legs = lShapeLegs()
        let steps = [
            RawStep(points: legs.north, instruction: first, distance: 300),
            RawStep(points: legs.east, instruction: turn, distance: 200),
        ]
        return leadingZero ? [RawStep(points: [legs.north[0]], instruction: "", distance: 0)] + steps : steps
    }

    /// Điểm cuối L-shape, nơi MapKit đặt bước đến nơi.
    static var lShapeEnd: Coordinate {
        lShapeLegs().east[lShapeLegs().east.count - 1]
    }

    /// Chặng nối dài 30 m về phía Đông từ điểm cuối L-shape, như bước "đích ở bên phải" của MapKit.
    static func destinationLeg(_ instruction: String) -> RawStep {
        let tail = (1...3).map { offset(north: 300, east: 200 + Double($0) * pointSpacing) }
        return RawStep(points: [lShapeEnd] + tail, instruction: instruction, distance: 30)
    }
}
