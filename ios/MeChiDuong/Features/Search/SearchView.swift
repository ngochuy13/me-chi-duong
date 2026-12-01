import MapKit
import SwiftUI

struct SearchView: View {
    @Bindable var model: SearchModel
    let onSelect: (MKMapItem) -> Void
    @FocusState private var focused: Bool

    private enum Layout {
        static let margin: CGFloat = 16
        static let rowHeight: CGFloat = 64
        static let panelMaxHeight: CGFloat = 440
    }

    var body: some View {
        ZStack(alignment: .top) {
            Map(initialPosition: .userLocation(fallback: .automatic)) { UserAnnotation() }
                .mapControls {}
                .ignoresSafeArea()
            VStack(spacing: Layout.margin) {
                searchField
                panel
            }
            .padding(.horizontal, Layout.margin)
        }
        .task(id: model.query) { await model.search() }
    }

    private var searchField: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Đi đâu?", text: $model.query)
                .font(.title3)
                .focused($focused)
                .submitLabel(.search)
                .autocorrectionDisabled()
            if !model.query.isEmpty {
                Button("Xoá", systemImage: "xmark.circle.fill") { model.query = "" }
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, Layout.margin)
        .frame(minHeight: Layout.rowHeight)
        .glassSurface(in: Capsule())
    }

    @ViewBuilder
    private var panel: some View {
        if let error = model.error {
            Text(error)
                .font(.headline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: Layout.rowHeight)
                .glassSurface(in: RoundedRectangle(cornerRadius: 28))
        } else if !model.results.isEmpty {
            resultList
        }
    }

    private var resultList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(model.results, id: \.self) { item in
                    Button { pick(item) } label: { ResultRow(item: item, minHeight: Layout.rowHeight) }
                        .buttonStyle(.plain)
                    if item != model.results.last { Divider() }
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: Layout.panelMaxHeight)
        .fixedSize(horizontal: false, vertical: true)
        .glassSurface(in: RoundedRectangle(cornerRadius: 28))
    }

    private func pick(_ item: MKMapItem) {
        focused = false
        onSelect(item)
    }
}

private struct ResultRow: View {
    let item: MKMapItem
    let minHeight: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(item.displayName).font(.headline)
            if !item.addressLine.isEmpty {
                Text(item.addressLine).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .leading)
        .padding(.horizontal, 20)
        .contentShape(Rectangle())
    }
}
