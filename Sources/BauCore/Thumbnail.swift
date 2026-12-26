import AppKit
import Photos
import QuickLookThumbnailing

/// Miniatura de um item já guardado, se ele ainda estiver no Mac.
public enum Thumbnail {
    private static let size = CGSize(width: 32, height: 32)

    public static func load(_ key: String) async -> CGImage? {
        key.hasPrefix("p:") ? await photo(String(key.dropFirst(2))) : await file(key.dropFirst(2))
    }

    private static func photo(_ identifier: String) async -> CGImage? {
        guard PhotosSource.isAuthorized,
              let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else { return nil }
        let options = PHImageRequestOptions()
        options.deliveryMode = .fastFormat // responde uma vez só
        options.resizeMode = .fast
        return await withCheckedContinuation { done in
            PHImageManager.default().requestImage(
                for: asset, targetSize: CGSize(width: 64, height: 64), contentMode: .aspectFill, options: options
            ) { image, _ in done.resume(returning: image?.cgImage(forProposedRect: nil, context: nil, hints: nil)) }
        }
    }

    private static func file(_ rest: Substring) async -> CGImage? {
        let url = URL(filePath: String(rest.prefix { $0 != "|" }))
        let request = QLThumbnailGenerator.Request(fileAt: url, size: size, scale: 2, representationTypes: .thumbnail)
        return try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).cgImage
    }
}
