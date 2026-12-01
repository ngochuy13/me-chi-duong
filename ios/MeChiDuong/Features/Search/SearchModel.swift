import MapKit
import Observation

@MainActor @Observable
final class SearchModel {
    static let notFoundMessage = "Không tìm thấy địa điểm"
    static let debounce: Duration = .milliseconds(300)
    /// Bán kính vùng ưu tiên quanh vị trí hiện tại, mét.
    static let regionRadius: CLLocationDistance = 30_000

    var query = ""
    private(set) var results: [MKMapItem] = []
    private(set) var error: String?

    @ObservationIgnored private let location: LocationService

    init(location: LocationService) {
        self.location = location
    }

    /// Gọi từ `.task(id: query)`: task cũ bị huỷ khi gõ tiếp nên chỉ lần gõ cuối chạy tới `MKLocalSearch`.
    func search() async {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return reset() }
        try? await Task.sleep(for: Self.debounce)
        guard !Task.isCancelled else { return }
        let items = await fetch(text)
        guard !Task.isCancelled else { return }
        results = items
        error = items.isEmpty ? Self.notFoundMessage : nil
    }

    private func reset() {
        results = []
        error = nil
    }

    private func fetch(_ text: String) async -> [MKMapItem] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = text
        if let region { request.region = region }
        let response = try? await MKLocalSearch(request: request).start()
        return response?.mapItems ?? []
    }

    /// Không có vị trí thì tìm không giới hạn vùng.
    private var region: MKCoordinateRegion? {
        guard let coordinate = location.freshFix()?.coordinate else { return nil }
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: coordinate.lat, longitude: coordinate.lon),
            latitudinalMeters: Self.regionRadius * 2, longitudinalMeters: Self.regionRadius * 2
        )
    }
}
