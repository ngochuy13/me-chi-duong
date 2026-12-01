import Foundation

/// MapKit nói rõ rẽ trái hay phải bằng lời; hình học đôi khi lệch (ngã tư xiên, điểm nối lệch). Mũi tên sai trên đồng hồ
/// còn tệ hơn không có, nên bên rẽ lấy theo lời chỉ dẫn, còn độ gắt (chếch/rẽ/gắt/quay đầu) giữ theo hình học.
enum InstructionSide {
    static let leftWords: Set<String> = ["left", "trái"]
    static let rightWords: Set<String> = ["right", "phải"]
    static let uTurnPhrases = ["u-turn", "u turn", "uturn", "quay đầu"]
    /// Lời "giữ/chếch về một bên" (ngã ba chia nhánh): luôn là chếch, dù hình học cho góc lớn hơn.
    static let keepPhrases = ["keep", "bear", "giữ", "đi về phía", "chếch"]
    /// Lời "đích ở bên phải/trái" của bước cuối. So khớp giữ dấu: bỏ dấu thì "đích" trùng "dich" của phố Dịch Vọng
    /// mà MapKit tiếng Anh viết không dấu ("Turn right onto Dich Vong").
    static let destinationPhrases = ["destination", "điểm đến", "đích"]

    /// `geometric` đã được chỉnh bên rẽ theo `instruction`; giữ nguyên khi lời chỉ dẫn không nêu bên (vòng xuyến, "Đi tiếp")
    /// hoặc nêu cả hai bên.
    static func reconcile(_ geometric: Maneuver, instruction: String) -> Maneuver {
        guard geometric != .arrive else { return geometric }
        let text = fold(instruction)
        let side = declaredSide(in: text)
        if containsAny(of: uTurnPhrases, in: text) {
            return side == .right ? .uTurnRight : .uTurnLeft
        }
        guard let side else { return geometric }
        if containsAny(of: keepPhrases, in: text) { return side == .left ? .slightLeft : .slightRight }
        return geometric.turning(side)
    }

    /// `instruction` nói về vị trí đích (bước "The destination is on your right").
    static func namesDestination(_ instruction: String) -> Bool {
        containsAny(of: destinationPhrases, in: fold(instruction, options: .caseInsensitive), options: .caseInsensitive)
    }

    enum Side { case left, right }

    private static func declaredSide(in text: String) -> Side? {
        let words = Set(Self.words(of: text))
        let hasLeft = !words.isDisjoint(with: leftWords.map { fold($0) })
        let hasRight = !words.isDisjoint(with: rightWords.map { fold($0) })
        guard hasLeft != hasRight else { return nil }
        return hasLeft ? .left : .right
    }

    /// `phrases` (đã/chưa fold đều được) có xuất hiện trong `text` đã fold cùng `options`, khớp theo ranh giới từ.
    private static func containsAny(
        of phrases: [String], in text: String, options: String.CompareOptions = defaultFolding
    ) -> Bool {
        let padded = " " + words(of: text).joined(separator: " ") + " "
        return phrases.contains { padded.contains(" " + words(of: fold($0, options: options)).joined(separator: " ") + " ") }
    }

    private static func words(of text: String) -> [String] {
        text.split { !$0.isLetter }.map(String.init)
    }

    /// Mặc định không phân biệt hoa/thường và dấu, để "Rẽ trái" khớp "re trai".
    private static let defaultFolding: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]

    private static func fold(_ text: String, options: String.CompareOptions = defaultFolding) -> String {
        text.folding(options: options, locale: nil)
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
