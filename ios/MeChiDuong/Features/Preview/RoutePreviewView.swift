import MapKit
import NavCore
import SwiftUI

struct RoutePreviewView: View {
    let onBack: () -> Void
    let onStart: (Route) -> Void
    @State private var model: RoutePreviewModel
    @State private var camera: MapCameraPosition = .userLocation(fallback: .automatic)

    init(
        destination: MKMapItem, services: AppServices,
        onBack: @escaping () -> Void, onStart: @escaping (Route) -> Void
    ) {
        _model = State(initialValue: RoutePreviewModel(
            destination: destination, routes: services.routes, location: services.location
        ))
        self.onBack = onBack
        self.onStart = onStart
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            map.ignoresSafeArea()
            backButton
        }
        .safeAreaInset(edge: .bottom) {
            RoutePreviewCard(model: model, onRetry: reload, onStart: onStart)
        }
        .task { await model.load() }
        .onChange(of: model.route?.distance) { frameRoute() }
    }

    private var map: some View {
        Map(position: $camera) {
            UserAnnotation()
            Marker(model.destination.displayName, coordinate: model.destination.coordinate)
            if let route = model.route {
                MapPolyline(coordinates: route.coordinates).stroke(.tint, lineWidth: 6)
            }
        }
    }

    private var backButton: some View {
        Button("Quay lại", systemImage: "chevron.left", action: onBack)
            .labelStyle(.iconOnly)
            .font(.title2.bold())
            .frame(width: 60, height: 60)
            .glassSurface(in: Circle())
            .padding(16)
    }

    private func reload() {
        Task { await model.load() }
    }

    private func frameRoute() {
        guard let route = model.route else { return }
        withAnimation(.smooth) { camera = .rect(route.boundingRect) }
    }
}
