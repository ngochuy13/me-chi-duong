/// Chạy các việc async đúng thứ tự xếp hàng. Mỗi việc một `Task` rời nhau thì không có thứ tự nào được đảm bảo
/// (dòng log đảo chỗ, thông báo "100 m" cũ đè "Ngay bây giờ"), nên mọi việc đi qua một hàng đợi và một tác vụ duy nhất.
/// Tạo lúc bắt đầu dùng (không trong `init` của model SwiftUI có thể bị dựng thừa) vì tác vụ chạy ngay khi tạo.
@MainActor
final class SerialTaskQueue {
    typealias Job = @MainActor @Sendable () async -> Void

    private let continuation: AsyncStream<Job>.Continuation
    private let drain: Task<Void, Never>

    init() {
        let (stream, continuation) = AsyncStream.makeStream(of: Job.self)
        self.continuation = continuation
        drain = Task {
            for await job in stream { await job() }
        }
    }

    /// Bỏ qua khi hàng đợi đã `finish`.
    func enqueue(_ job: @escaping Job) {
        continuation.yield(job)
    }

    /// Chạy nốt các việc đã xếp rồi đóng hàng đợi; gọi lại nhiều lần vẫn an toàn.
    func finish() async {
        continuation.finish()
        await drain.value
    }
}
