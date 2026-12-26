import Foundation

/// Fotos e vídeos soltos numa pasta escolhida.
public enum FolderSource {
    static let photos: Set<String> = [
        "jpg", "jpeg", "heic", "heif", "png", "gif", "webp", "tif", "tiff", "avif", "jxl", "bmp",
        "dng", "cr2", "cr3", "nef", "arw", "raf", "orf", "rw2"
    ]
    static let videos: Set<String> = ["mov", "mp4", "m4v", "avi", "mkv", "3gp", "webm", "mts", "m2ts"]
    /// Pastas de programa: imagem de lá não é foto de ninguém.
    static let ignored: Set<String> = ["node_modules", "DerivedData", "build", "Pods", "vendor"]
    /// Arquivo mexido agora pode ainda estar sendo gravado.
    static let settle: TimeInterval = 15
    private static let fields: Set<URLResourceKey> = [
        .isRegularFileKey, .isDirectoryKey, .fileSizeKey, .contentModificationDateKey, .creationDateKey
    ]

    public struct Item: Sendable {
        public let url: URL
        public let key: String
        public let info: AssetInfo
        public let modified: Date
    }

    /// Um arquivo escolhido na mão, sem esperar ele assentar.
    public static func item(at url: URL) -> Item? {
        guard isMedia(url), let values = try? url.resourceValues(forKeys: fields), values.isRegularFile == true else { return nil }
        return item(url, values)
    }

    private static func item(_ url: URL, _ values: URLResourceValues) -> Item? {
        guard let size = values.fileSize, size > 0, let modified = values.contentModificationDate else { return nil }
        let created = min(values.creationDate ?? modified, modified)
        let key = "a:\(url.path)|\(size)|\(Int(modified.timeIntervalSince1970))"
        let info = AssetInfo(name: url.lastPathComponent, created: created, modified: modified)
        return Item(url: url, key: key, info: info, modified: modified)
    }

    /// O macOS marca o arquivo quando a captura é feita, então o nome e a pasta não importam.
    public static func isScreenshot(_ url: URL) -> Bool {
        getxattr(url.path, "com.apple.metadata:kMDItemIsScreenCapture", nil, 0, 0, 0) > 0
    }

    public static func isMedia(_ url: URL) -> Bool {
        let kind = url.pathExtension.lowercased()
        return photos.contains(kind) || videos.contains(kind)
    }

    public static func items(in folder: URL, now: Date = .now) -> [Item] {
        guard let walker = FileManager.default.enumerator(
            at: folder, includingPropertiesForKeys: Array(fields), options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }
        var found: [Item] = []
        for case let url as URL in walker {
            guard let values = try? url.resourceValues(forKeys: fields) else { continue }
            if values.isDirectory == true {
                if ignored.contains(url.lastPathComponent) { walker.skipDescendants() }
                continue
            }
            guard values.isRegularFile == true, isMedia(url), let item = item(url, values),
                  now.timeIntervalSince(item.modified) > settle else { continue }
            found.append(item)
        }
        return found
    }
}
