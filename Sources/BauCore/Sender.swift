import Foundation

/// Guarda um item de cada vez: tira a impressão digital, pergunta se já está lá e só então envia.
public struct Sender: Sendable {
    public struct Sent: Sendable {
        public let name: String
        public let receipt: Receipt
    }

    private struct HiddenVideo {
        let id: String
        let checksum: Data
        let bytes: Int64
    }

    private struct Part {
        let file: URL
        let info: AssetInfo
        let checksum: Data
        let bytes: Int64

        init(file: URL, info: AssetInfo) throws {
            self.file = file
            self.info = info
            checksum = try Checksum.sha1(of: file)
            bytes = Int64(try file.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0)
        }
    }

    private let client: GalleryClient
    private let folder: URL

    public init(client: GalleryClient, folder: URL) {
        self.client = client
        self.folder = folder
    }

    /// Sobra de uma rodada interrompida não fica ocupando o disco.
    public func prepare() throws {
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    /// `nil` quando o arquivo sumiu antes de chegar a vez dele.
    public func send(file: FolderSource.Item, progress: UploadProgress) async throws -> Sent? {
        guard FileManager.default.fileExists(atPath: file.url.path) else { return nil }
        let part = try Part(file: file.url, info: file.info)
        if try await client.existing(part.checksum) == nil {
            _ = try await client.upload(part.file, info: part.info, checksum: part.checksum, progress: progress)
        }
        return Sent(name: part.info.name, receipt: Receipt(checksums: [part.checksum], bytes: part.bytes))
    }

    public func send(photo key: String, progress: UploadProgress) async throws -> Sent? {
        guard let original = try await PhotosSource.export(key, part: .main, to: folder) else { return nil }
        defer { try? FileManager.default.removeItem(at: original.file) }
        let photo = try Part(file: original.file, info: original.info)
        let video = try await sendHiddenVideo(of: key)
        if try await client.existing(photo.checksum) == nil {
            var info = photo.info
            info.livePhotoVideoID = video?.id
            _ = try await client.upload(photo.file, info: info, checksum: photo.checksum, progress: progress)
        }
        let checksums = [photo.checksum] + (video.map { [$0.checksum] } ?? [])
        return Sent(name: photo.info.name, receipt: Receipt(checksums: checksums, bytes: photo.bytes + (video?.bytes ?? 0)))
    }

    /// O vídeo da Live Photo vai antes, para a foto já nascer ligada a ele.
    private func sendHiddenVideo(of key: String) async throws -> HiddenVideo? {
        guard let original = try await PhotosSource.export(key, part: .livePhotoVideo, to: folder) else { return nil }
        defer { try? FileManager.default.removeItem(at: original.file) }
        var info = original.info
        info.isHidden = true
        let video = try Part(file: original.file, info: info)
        let known = try await client.existing(video.checksum)
        let id = if let known { known } else { try await client.upload(video.file, info: info, checksum: video.checksum) }
        return HiddenVideo(id: id, checksum: video.checksum, bytes: video.bytes)
    }
}
