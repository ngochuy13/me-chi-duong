import NavCore
import SwiftUI

extension Maneuver {
    /// Tên SF Symbol vẽ khúc rẽ.
    var symbolName: String {
        switch self {
        case .straight: "arrow.up"
        case .slightLeft: "arrow.up.left"
        case .left: "arrow.turn.up.left"
        case .sharpLeft: "arrow.turn.down.left"
        case .uTurnLeft: "arrow.uturn.left"
        case .slightRight: "arrow.up.right"
        case .right: "arrow.turn.up.right"
        case .sharpRight: "arrow.turn.down.right"
        case .uTurnRight: "arrow.uturn.right"
        case .arrive: "flag.checkered"
        }
    }
}

/// Mũi tên khúc rẽ cỡ lớn, đọc được ở một cái liếc mắt.
struct ManeuverGlyph: View {
    let maneuver: Maneuver

    var body: some View {
        Image(systemName: maneuver.symbolName)
            .font(.system(size: 140, weight: .bold))
            .symbolRenderingMode(.hierarchical)
            .contentTransition(.symbolEffect(.replace))
            .accessibilityHidden(true)
    }
}
