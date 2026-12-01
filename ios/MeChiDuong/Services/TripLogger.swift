import Foundation

/// Ghi nhật ký chuyến đi dạng JSON Lines (`{"t": ISO8601, "e": sự kiện}`) để xem lại khi gỡ lỗi.
actor TripLogger {
    private struct Line: Encodable {
        let t: String
        let e: String
    }

    private let directory: URL
    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.withoutEscapingSlashes, .sortedKeys]
        return encoder
    }()
    private var handle: FileHandle?
    private var fileURL: URL?

    init(directory: URL = TripLogger.defaultDirectory) {
        self.directory = directory
    }

    static var defaultDirectory: URL {
        URL.documentsDirectory.appending(path: "trips", directoryHint: .isDirectory)
    }

    func start(destination: String) {
        closeHandle()
        guard let url = makeFile() else { return }
        fileURL = url
        handle = try? FileHandle(forWritingTo: url)
        log("start: \(destination)")
    }

    func log(_ event: String) {
        guard let handle else { return }
        let line = Line(t: Date.now.formatted(.iso8601), e: event)
        guard var data = try? encoder.encode(line) else { return }
        data.append(0x0A)
        try? handle.write(contentsOf: data)
    }

    /// Đóng file và trả đường dẫn; nil nếu chưa `start`.
    func finish() -> URL? {
        guard let url = fileURL else { return nil }
        log("finish")
        closeHandle()
        fileURL = nil
        return url
    }

    private func closeHandle() {
        try? handle?.close()
        handle = nil
    }

    private func makeFile() -> URL? {
        let url = directory.appending(path: "\(Self.fileStamp()).jsonl")
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            guard FileManager.default.createFile(atPath: url.path, contents: nil) else { return nil }
            return url
        } catch {
            return nil
        }
    }

    /// Có cả giây: dừng rồi đi lại trong cùng phút không ghi đè log chuyến trước.
    private static func fileStamp() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd-HHmmss"
        return formatter.string(from: .now)
    }
}
