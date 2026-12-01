import SwiftUI

/// Kiểu nút cao, chữ lớn để bấm khi đeo găng; dùng cho cả `Button` lẫn `ShareLink`.
struct BigButtonStyle: ButtonStyle {
    var tint: Color?
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title.bold())
            .frame(maxWidth: .infinity, minHeight: 72)
            .contentShape(Capsule())
            .foregroundStyle(tint == nil ? Color.primary : Color.white)
            .glassSurface(in: Capsule(), tint: tint)
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.5)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.smooth(duration: 0.15), value: configuration.isPressed)
    }
}

struct BigButton: View {
    let title: String
    var tint: Color?
    let action: () -> Void

    var body: some View {
        Button(title, action: action).buttonStyle(BigButtonStyle(tint: tint))
    }
}
