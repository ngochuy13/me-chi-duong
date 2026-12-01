import NavCore
import SwiftUI

/// Thẻ nổi ở đáy màn xem trước: tên đích, tóm tắt/lỗi, cảnh báo cao tốc, nút Đi.
struct RoutePreviewCard: View {
    static let highwayWarningText = "Lộ trình có đoạn cao tốc — xe máy không được đi"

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
            if route.hasHighways { highwayWarning }
        case .failed(let message):
            Text(message).font(.body).foregroundStyle(.red)
        }
    }

    /// MapKit vẫn có thể cho đi cao tốc dù đã xin né: báo rõ để người lái chọn đích khác hoặc tự tránh.
    private var highwayWarning: some View {
        Label(Self.highwayWarningText, systemImage: "exclamationmark.triangle.fill")
            .font(.headline)
            .foregroundStyle(.orange)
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
