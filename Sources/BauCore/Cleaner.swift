import Foundation

/// O que pode sair do Mac porque já está no servidor.
public struct CleanPlan: Sendable, Equatable {
    public struct Entry: Sendable, Equatable {
        public let key: String
        public let receipt: Receipt
        /// Só para arquivo de pasta; foto do app Fotos é achada pela chave.
        public let url: URL?

        public init(key: String, receipt: Receipt, url: URL?) {
            self.key = key
            self.receipt = receipt
            self.url = url
        }
    }

    public let entries: [Entry]
    public init(entries: [Entry]) { self.entries = entries }

    public var count: Int { entries.count }
    public var isEmpty: Bool { entries.isEmpty }
    public var bytes: Int64 { entries.reduce(0) { $0 + $1.receipt.bytes } }
}

/// Limpa só o que a galeria confirma, na hora, que tem.
/// Nada é apagado de vez: foto vai para Apagados Recentemente, arquivo vai para o Lixo.
public struct Cleaner: Sendable {
    static let batch = 200
    private let client: GalleryClient
    private let discard: @Sendable (URL) throws -> Void

    public init(client: GalleryClient, discard: @escaping @Sendable (URL) throws -> Void = Cleaner.toTrash) {
        self.client = client
        self.discard = discard
    }

    public static func toTrash(_ url: URL) throws { try FileManager.default.trashItem(at: url, resultingItemURL: nil) }

    /// Os itens cujas partes estão todas na galeria e fora da lixeira dela.
    public func confirmed(_ plan: CleanPlan) async throws -> CleanPlan {
        let checksums = Array(Set(plan.entries.flatMap(\.receipt.checksums)))
        var kept: Set<Data> = []
        for start in stride(from: 0, to: checksums.count, by: Self.batch) {
            try Task.checkCancellation()
            kept.formUnion(try await client.kept(Array(checksums[start..<min(start + Self.batch, checksums.count)])))
        }
        return CleanPlan(entries: plan.entries.filter { !$0.receipt.isRefused && kept.isSuperset(of: $0.receipt.checksums) })
    }

    /// Manda os arquivos para o Lixo, conferindo antes se cada um continua igual ao que foi enviado. Devolve os que saíram.
    public func trash(_ plan: CleanPlan) async throws -> CleanPlan {
        var gone: [CleanPlan.Entry] = []
        for entry in plan.entries {
            try Task.checkCancellation()
            guard let url = entry.url, let sent = entry.receipt.checksums.first,
                  let now = try? Checksum.sha1(of: url), now == sent else { continue }
            if (try? discard(url)) != nil { gone.append(entry) }
        }
        return CleanPlan(entries: gone)
    }
}
