import Foundation
import ReminderCore

/// Stores break history as a JSON file. Keeps only the last `retentionDays` days.
public final class HistoryStore {
    public static let defaultRetentionDays = 90

    private let fileURL: URL
    private let retentionDays: Int
    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()
    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    public init(fileURL: URL = HistoryStore.defaultFileURL, retentionDays: Int = HistoryStore.defaultRetentionDays) {
        self.fileURL = fileURL
        self.retentionDays = retentionDays
    }

    public static var defaultFileURL: URL {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return directory.appendingPathComponent("history.json")
    }

    public func load() -> [HistoryEntry] {
        guard let data = try? Data(contentsOf: fileURL),
              let entries = try? decoder.decode([HistoryEntry].self, from: data) else { return [] }
        return entries
    }

    /// Adds entries, replacing existing ones for the same reminder (same kind and scheduled time).
    /// Returns the resulting history, newest first.
    @discardableResult
    public func record(_ newEntries: [HistoryEntry], now: Date = Date()) -> [HistoryEntry] {
        var entries = load()
        for entry in newEntries {
            entries.removeAll { $0.kind == entry.kind && $0.scheduledAt == entry.scheduledAt }
            entries.append(entry)
        }
        let cutoff = now.addingTimeInterval(TimeInterval(-retentionDays * 86_400))
        entries = entries.filter { $0.scheduledAt >= cutoff }.sorted { $0.scheduledAt > $1.scheduledAt }
        write(entries)
        return entries
    }

    public func clear() {
        try? FileManager.default.removeItem(at: fileURL)
    }

    private func write(_ entries: [HistoryEntry]) {
        guard let data = try? encoder.encode(entries) else { return }
        try? FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: fileURL, options: .atomic)
    }
}
