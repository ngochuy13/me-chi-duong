import Foundation

/// MapKit nói rõ rẽ trái hay phải bằng lời; hình học đôi khi lệch (ngã tư xiên, điểm nối lệch). Mũi tên sai trên đồng hồ
/// còn tệ hơn không có, nên bên rẽ lấy theo lời chỉ dẫn, còn độ gắt (chếch/rẽ/gắt/quay đầu) giữ theo hình học.
enum InstructionSide {
    static let leftWords: Set<String> = ["left", "trái"]
    static let rightWords: Set<String> = ["right", "phải"]
    static let uTurnPhrases = ["u-turn", "u turn", "uturn", "quay đầu"]

    /// `geometric` đã được chỉnh bên rẽ theo `instruction`; giữ nguyên khi lời chỉ dẫn không nêu bên (vòng xuyến, "Đi tiếp")
    /// hoặc nêu cả hai bên.
    static func reconcile(_ geometric: Maneuver, instruction: String) -> Maneuver {
        guard geometric != .arrive else { return geometric }
        let text = fold(instruction)
        let side = declaredSide(in: text)
        if uTurnPhrases.contains(where: { text.contains(fold($0)) }) {
            return side == .right ? .uTurnRight : .uTurnLeft
        }
        guard let side else { return geometric }
        return geometric.turning(side)
    }

    enum Side { case left, right }

    private static func declaredSide(in text: String) -> Side? {
        let words = Set(text.split { !$0.isLetter }.map(String.init))
        let hasLeft = !words.isDisjoint(with: leftWords.map(fold))
        let hasRight = !words.isDisjoint(with: rightWords.map(fold))
        guard hasLeft != hasRight else { return nil }
        return hasLeft ? .left : .right
    }

    /// Không phân biệt hoa/thường và dấu, để "Rẽ trái" khớp "re trai".
    private static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }
}

private extension Maneuver {
    /// Cùng độ gắt, đổi sang bên `side`; đi thẳng thành rẽ thường.
    func turning(_ side: InstructionSide.Side) -> Maneuver {
        let isLeft = side == .left
        switch self {
        case .straight, .left, .right: return isLeft ? .left : .right
        case .slightLeft, .slightRight: return isLeft ? .slightLeft : .slightRight
        case .sharpLeft, .sharpRight: return isLeft ? .sharpLeft : .sharpRight
        case .uTurnLeft, .uTurnRight: return isLeft ? .uTurnLeft : .uTurnRight
        case .arrive: return self
        }
    }
}
