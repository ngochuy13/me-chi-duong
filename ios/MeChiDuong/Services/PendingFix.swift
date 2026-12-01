import Foundation
import NavCore

/// Hàng đợi người chờ "mẫu vị trí kế tiếp". Mỗi continuation bị gỡ khỏi từ điển trước khi resume nên chỉ resume đúng một lần
/// (dù mẫu tới, lỗi hay hết giờ đến trước).
@MainActor
final class PendingFix {
    private var waiters: [UUID: CheckedContinuation<Fix?, Never>] = [:]

    func wait(timeout: Duration) async -> Fix? {
        let id = UUID()
        return await withCheckedContinuation { continuation in
            waiters[id] = continuation
            Task { [weak self] in
                try? await Task.sleep(for: timeout)
                self?.resolve(id, with: nil)
            }
        }
    }

    func resolveAll(with fix: Fix?) {
        let pending = waiters
        waiters = [:]
        pending.values.forEach { $0.resume(returning: fix) }
    }

    private func resolve(_ id: UUID, with fix: Fix?) {
        waiters.removeValue(forKey: id)?.resume(returning: fix)
    }
}
