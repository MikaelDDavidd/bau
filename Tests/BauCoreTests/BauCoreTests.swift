import Foundation
import Testing
@testable import BauCore

private func scratch() throws -> URL {
    let folder = URL.temporaryDirectory.appending(path: "bau-teste-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
}

@Test func headerCarriesAccentsAndQuotes() {
    let day = Date(timeIntervalSince1970: 0)
    var info = AssetInfo(name: "férias \"100%\".jpg", created: day, modified: day)
    info.isFavorite = true
    #expect(info.header == "original-file-name=%\"f%c3%a9rias %22100%25%22.jpg\", file-created-at=\"1970-01-01T00:00:00Z\", "
        + "file-modified-at=\"1970-01-01T00:00:00Z\", is-favorite=?1")
}

@Test func checksumMatchesKnownValue() throws {
    let folder = try scratch()
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appending(path: "a.jpg")
    try Data("abc".utf8).write(to: file)
    #expect(try Checksum.sha1(of: file).map { String(format: "%02x", $0) }.joined() == "a9993e364706816aba3e25717850c26c9cd0d89d")
}

@Test func ledgerSurvivesRestartAndBrokenLine() async throws {
    let folder = try scratch()
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appending(path: "guardados.txt")
    let receipt = Receipt(checksums: [Data([1, 2]), Data([3])], bytes: 42)
    try await Ledger(file: file).add("a:/x|1|2", receipt)
    let handle = try FileHandle(forWritingTo: file)
    try handle.seekToEnd()
    try handle.write(contentsOf: Data("a:/cort".utf8)) // o Mac desligou no meio da gravação
    try handle.close()
    try await Ledger(file: file).add("a:/z|1|2", .refused)

    let reopened = Ledger(file: file)
    #expect(await reopened.receipts() == ["a:/x|1|2": receipt])
    #expect(await reopened.refusedCount() == 1)
    #expect(await reopened.missing(from: ["a:/x|1|2", "a:/z|1|2", "a:/cort"]) == ["a:/cort"])
}

@Test func folderFindsOnlyFinishedMedia() throws {
    let folder = try scratch()
    defer { try? FileManager.default.removeItem(at: folder) }
    for name in ["ok.JPG", "video.mov", "nota.txt", ".oculta.jpg", "vazia.png", "node_modules/icone.png", "sub/outra.heic"] {
        let file = folder.appending(path: name)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data((name == "vazia.png" ? "" : name).utf8).write(to: file)
    }
    let later = Date.now + 60
    #expect(Set(FolderSource.items(in: folder, now: later).map(\.info.name)) == ["ok.JPG", "video.mov", "outra.heic"])
    #expect(FolderSource.items(in: folder).isEmpty) // acabou de ser gravado: espera assentar
    #expect(FolderSource.item(at: folder.appending(path: "ok.JPG")) != nil)
    #expect(FolderSource.item(at: folder.appending(path: "nota.txt")) == nil)
    let shot = folder.appending(path: "ok.JPG")
    #expect(!FolderSource.isScreenshot(shot))
    #expect(setxattr(shot.path, "com.apple.metadata:kMDItemIsScreenCapture", "1", 1, 0, 0) == 0)
    #expect(FolderSource.isScreenshot(shot))
}
