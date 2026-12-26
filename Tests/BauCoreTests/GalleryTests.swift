import Foundation
import Testing
@testable import BauCore

/// Conversa com uma galeria de verdade, descartável. Só roda com BAU_TESTE_URL (ver docs/engenharia.md); nunca com a galeria em uso.
private let testGallery = ProcessInfo.processInfo.environment["BAU_TESTE_URL"].flatMap(URL.init(string:))

@Suite(.enabled(if: testGallery != nil), .serialized)
struct GalleryTests {
    /// PNG de 1x1, com um texto no fim para cada arquivo ter a sua impressão digital.
    private func picture(_ name: String, in folder: URL) throws -> FolderSource.Item {
        let pixel = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="
        let file = folder.appending(path: name)
        try (#require(Data(base64Encoded: pixel)) + Data(UUID().uuidString.utf8)).write(to: file)
        return try #require(FolderSource.item(at: file))
    }

    @Test func sendsOnceAndCleansOnlyWhatIsThere() async throws {
        let base = try #require(testGallery)
        let folder = URL.temporaryDirectory.appending(path: "bau-galeria-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        await #expect(throws: BauError.wrongLogin) {
            try await GalleryClient(base: base).createKey(email: "teste@bau.test", password: "errada", device: "Teste")
        }
        let password = try #require(ProcessInfo.processInfo.environment["BAU_TESTE_SENHA"])
        let key = try await GalleryClient(base: base).createKey(email: "teste@bau.test", password: password, device: "Teste")
        let client = GalleryClient(key: key, base: base)
        #expect(try await client.freeSpace() > 0)

        let sender = Sender(client: client, folder: folder.appending(path: "tmp"))
        try sender.prepare()
        let photo = try picture("coração \"1\".png", in: folder)
        let progress = UploadProgress { _ in }
        let first = try #require(try await sender.send(file: photo, progress: progress))
        let again = try #require(try await sender.send(file: photo, progress: progress))
        #expect(first.receipt == again.receipt)
        #expect(try await client.existing(first.receipt.checksums[0]) != nil)

        // Nunca enviada, e enviada mas mexida depois: nenhuma das duas pode sair do Mac.
        let never = try picture("nunca.png", in: folder)
        let edited = try picture("mexida.png", in: folder)
        let sentEdited = try #require(try await sender.send(file: edited, progress: progress))
        try Data("outra coisa".utf8).write(to: edited.url)
        let neverReceipt = Receipt(checksums: [try Checksum.sha1(of: never.url)], bytes: 1)
        let plan = CleanPlan(entries: [
            .init(key: photo.key, receipt: first.receipt, url: photo.url),
            .init(key: never.key, receipt: neverReceipt, url: never.url),
            .init(key: edited.key, receipt: sentEdited.receipt, url: edited.url)
        ])
        let cleaner = Cleaner(client: client) { try FileManager.default.removeItem(at: $0) }
        let safe = try await cleaner.confirmed(plan)
        #expect(Set(safe.entries.map(\.key)) == [photo.key, edited.key])
        #expect(try await cleaner.trash(safe).entries.map(\.key) == [photo.key])
        #expect(FileManager.default.fileExists(atPath: never.url.path))
        #expect(FileManager.default.fileExists(atPath: edited.url.path))
    }

    @Test func badKeyAndMissingServerAreTold() async throws {
        let base = try #require(testGallery)
        await #expect(throws: BauError.unauthorized) { try await GalleryClient(key: "nada", base: base).freeSpace() }
        let nowhere = try #require(URL(string: "http://127.0.0.1:9"))
        await #expect(throws: BauError.offline) { try await GalleryClient(key: "nada", base: nowhere).freeSpace() }
    }
}
