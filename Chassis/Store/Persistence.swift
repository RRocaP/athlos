//  Persistence.swift — Chassis
//  Codable + FileManager, not SwiftData.
//
//  WHY: the whole document is one small value (a 60-session log is tens of KB), it is read
//  in full on every derive pass and written as a whole, and it must be exportable as one
//  file the athlete can mail to himself — SwiftData buys relational querying and migration
//  machinery this app never uses, and charges for it with schema versioning and a model
//  container the pure-Swift maths above cannot be tested against.
//  FAILURE BEHAVIOUR: a write is atomic (write to a sibling temp file, then replace), so a
//  crash mid-save leaves the previous good file intact. A decode failure never overwrites:
//  the unreadable file is renamed aside as `log-corrupt-<timestamp>.json` and the app starts
//  on a fresh document, so the worst case is a visible empty log next to a recoverable file,
//  never a silent one.

import Foundation

public enum StoreError: Error, Sendable {
    case decodeFailed(underlying: String, quarantinedAt: URL?)
    case writeFailed(underlying: String)
}

/// The persistence seam. The observable store owns exactly one of these.
public protocol TrainingLogStore: Sendable {
    /// Reads the document. Returns a fresh log when nothing has been saved yet.
    /// Throws only when a file existed and could not be read; the file is quarantined first.
    func load() throws -> TrainingLog

    /// Atomically replaces the document. Never partially writes.
    func save(_ log: TrainingLog) throws

    /// The bytes to hand to a share sheet. Pretty-printed, sorted keys, stable across runs.
    func exportData(_ log: TrainingLog) throws -> Data

    /// The file the document lives in, for the export filename and for diagnostics.
    var fileURL: URL { get }
}

public struct FileTrainingLogStore: TrainingLogStore {

    public let fileURL: URL

    /// FileManager.default is thread-safe for these operations; it is deliberately not stored.
    private var fileManager: FileManager { .default }

    /// Application Support/Chassis/log.json — backed up by iCloud/iTunes, invisible to the user.
    public init(directory: URL? = nil) {
        let fileManager = FileManager.default
        let base: URL
        if let directory {
            base = directory
        } else {
            let support = (try? fileManager.url(for: .applicationSupportDirectory,
                                                in: .userDomainMask,
                                                appropriateFor: nil, create: true))
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            base = support.appendingPathComponent("Chassis", isDirectory: true)
        }
        try? fileManager.createDirectory(at: base, withIntermediateDirectories: true)
        self.fileURL = base.appendingPathComponent("log.json")
    }

    private static func makeDecoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    private static func makeEncoder(pretty: Bool) -> JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = pretty ? [.prettyPrinted, .sortedKeys] : [.sortedKeys]
        return e
    }

    public func load() throws -> TrainingLog {
        guard fileManager.fileExists(atPath: fileURL.path) else { return TrainingLog() }
        let data: Data
        do { data = try Data(contentsOf: fileURL) }
        catch { throw StoreError.decodeFailed(underlying: "\(error)", quarantinedAt: nil) }
        do {
            return try Self.makeDecoder().decode(TrainingLog.self, from: data)
        } catch {
            let quarantine = quarantine(data)
            throw StoreError.decodeFailed(underlying: "\(error)", quarantinedAt: quarantine)
        }
    }

    public func save(_ log: TrainingLog) throws {
        do {
            let data = try Self.makeEncoder(pretty: false).encode(log)
            let temp = fileURL.deletingLastPathComponent()
                .appendingPathComponent("log-\(UUID().uuidString).tmp")
            try data.write(to: temp, options: .atomic)
            if fileManager.fileExists(atPath: fileURL.path) {
                _ = try fileManager.replaceItemAt(fileURL, withItemAt: temp)
            } else {
                try fileManager.moveItem(at: temp, to: fileURL)
            }
        } catch {
            throw StoreError.writeFailed(underlying: "\(error)")
        }
    }

    public func exportData(_ log: TrainingLog) throws -> Data {
        try Self.makeEncoder(pretty: true).encode(log)
    }

    /// Moves unreadable bytes aside so nothing is ever destroyed by a failed read.
    private func quarantine(_ data: Data) -> URL? {
        let stamp = Int(Date().timeIntervalSince1970)
        let url = fileURL.deletingLastPathComponent()
            .appendingPathComponent("log-corrupt-\(stamp).json")
        do { try data.write(to: url, options: .atomic); return url } catch { return nil }
    }
}

/// In-memory double for previews and tests. Same contract, no disk.
public final class InMemoryTrainingLogStore: TrainingLogStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: TrainingLog
    public let fileURL = URL(fileURLWithPath: "/dev/null")

    public init(_ initial: TrainingLog = TrainingLog()) { stored = initial }

    public func load() throws -> TrainingLog { lock.lock(); defer { lock.unlock() }; return stored }
    public func save(_ log: TrainingLog) throws { lock.lock(); defer { lock.unlock() }; stored = log }
    public func exportData(_ log: TrainingLog) throws -> Data {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try e.encode(log)
    }
}
