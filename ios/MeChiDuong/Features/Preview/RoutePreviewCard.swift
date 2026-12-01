import NavCore
import SwiftUI

/// Thẻ nổi ở đáy màn xem trước: tên đích, tóm tắt/lỗi, nút Đi.
struct RoutePreviewCard: View {
    let model: RoutePreviewModel
    let onRetry: () -> Void
    let onStart: (Route) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(model.destination.displayName).font(.title2.bold()).lineLimit(2)
            status
            action
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .glassSurface(in: RoundedRectangle(cornerRadius: 32))
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private var status: some View {
        switch model.state {
        case .loading:
            ProgressView("Đang tìm đường…")
        case .ready(let route):
            Text(RouteSummary.text(distance: route.distance, expectedTime: route.expectedTime))
                .font(.title3.weight(.semibold))
        case .failed(let message):
            Text(message).font(.body).foregroundStyle(.red)
        }
    }

    @ViewBuilder
    private var action: some View {
        switch model.state {
        case .loading:
            BigButton(title: "Đi", action: {}).disabled(true)
        case .ready(let route):
            BigButton(title: "Đi", tint: .accentColor) { onStart(route) }
        case .failed:
            BigButton(title: "Thử lại", action: onRetry)
        }
    }
}
