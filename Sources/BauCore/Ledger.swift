import Foundation

/// O comprovante de um item: a impressão digital do que foi enviado. Vazio quando a galeria não aceitou.
public struct Receipt: Sendable, Equatable {
    public let checksums: [Data]
    public let bytes: Int64

    public init(checksums: [Data], bytes: Int64) {
        self.checksums = checksums
        self.bytes = bytes
    }

    public static let refused = Receipt(checksums: [], bytes: 0)
    public var isRefused: Bool { checksums.isEmpty }

    var fields: String { checksums.map { $0.base64EncodedString() }.joined(separator: ",") + "\t\(bytes)" }

    init?(fields: [Substring]) {
        guard fields.count == 2, let bytes = Int64(fields[1]) else { return nil }
        let texts = fields[0].split(separator: ",")
        let checksums = texts.compactMap { Data(base64Encoded: String($0)) }
        guard checksums.count == texts.count else { return nil }
        self.init(checksums: checksums, bytes: bytes)
    }
}

/// O que já foi guardado, uma linha por item. Só cresce; perder o arquivo custa uma nova conferência, nunca foto repetida.
public actor Ledger {
    private let file: URL
    private var entries: [String: Receipt]?

    public init(file: URL) { self.file = file }

    public func missing(from candidates: [String]) -> [String] {
        let known = load()
        return candidates.filter { known[$0] == nil }
    }

    public func receipts() -> [String: Receipt] { load().filter { !$0.value.isRefused } }
    public func refusedCount() -> Int { load().values.count { $0.isRefused } }

    public func add(_ key: String, _ receipt: Receipt) throws {
        guard load()[key] == nil else { return }
        try append(key.replacing(/[\t\n]/, with: " ") + "\t" + receipt.fields + "\n")
        entries?[key] = receipt
    }

    /// Depois de uma rodada a lista sai da memória.
    public func release() { entries = nil }

    private func load() -> [String: Receipt] {
        if let entries { return entries }
        let text = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
        var loaded: [String: Receipt] = [:]
        // Linha cortada no meio (o Mac desligou gravando) é ignorada: o item só será conferido de novo.
        for line in text.split(separator: "\n") {
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
            guard let key = fields.first, let receipt = Receipt(fields: Array(fields.dropFirst())) else { continue }
            loaded[String(key)] = receipt
        }
        entries = loaded
        return loaded
    }

    private func append(_ line: String) throws {
        if !FileManager.default.fileExists(atPath: file.path) {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: file)
        }
        let handle = try FileHandle(forUpdating: file)
        defer { try? handle.close() }
        let end = try handle.seekToEnd()
        var prefix = ""
        if end > 0 {
            try handle.seek(toOffset: end - 1)
            if try handle.read(upToCount: 1) != Data("\n".utf8) { prefix = "\n" }
        }
        try handle.write(contentsOf: Data((prefix + line).utf8))
    }
}
