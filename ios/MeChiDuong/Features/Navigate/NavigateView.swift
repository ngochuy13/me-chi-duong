import MapKit
import NavCore
import SwiftUI

struct NavigateView: View {
    let onExit: () -> Void
    @State private var model: NavigateModel

    init(
        destination: MKMapItem, route: Route, services: AppServices, onExit: @escaping () -> Void
    ) {
        _model = State(initialValue: NavigateModel(
            destination: destination, route: route, routes: services.routes,
            location: services.location, notify: services.notify, logger: services.logger
        ))
        self.onExit = onExit
    }

    var body: some View {
        VStack(spacing: 24) {
            if let banner = model.banner { BannerView(text: banner) }
            Spacer(minLength: 0)
            instruction
            Spacer(minLength: 0)
            footer
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.smooth, value: model.banner)
        .task { model.start() }
    }

    @ViewBuilder
    private var instruction: some View {
        if let state = model.state {
            VStack(spacing: 12) {
                ManeuverGlyph(maneuver: state.maneuver)
                Text(RouteSummary.turnDistance(state.metersToManeuver)).font(.system(size: 56, weight: .bold))
                Text(state.instruction).font(.title2).multilineTextAlignment(.center)
                Text("Còn \(RouteSummary.kilometers(state.metersRemaining))")
                    .font(.title3.weight(.semibold)).foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        } else {
            ProgressView("Đang chờ tín hiệu GPS…").font(.title3)
        }
    }

    @ViewBuilder
    private var footer: some View {
        if model.isFinished {
            VStack(spacing: 12) {
                if let url = model.logURL {
                    ShareLink(item: url) { Text("Chia sẻ log chuyến đi") }.buttonStyle(BigButtonStyle())
                }
                BigButton(title: "Xong", tint: .accentColor, action: onExit)
            }
        } else {
            BigButton(title: "Dừng", tint: .red) { Task { await model.stop() } }
        }
    }
}

/// Dải cảnh báo nổi ở đầu màn.
private struct BannerView: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .font(.headline)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .glassSurface(in: RoundedRectangle(cornerRadius: 24), tint: .orange)
            .transition(.move(edge: .top).combined(with: .opacity))
    }
}
