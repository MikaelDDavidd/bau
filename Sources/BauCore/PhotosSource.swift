import Foundation
import Photos

/// A biblioteca do app Fotos. Só lê; o que está no iCloud é baixado para uma pasta temporária na hora de enviar.
public enum PhotosSource {
    public struct Original: Sendable {
        public let file: URL
        public var info: AssetInfo
    }

    public static var isAuthorized: Bool {
        [.authorized, .limited].contains(PHPhotoLibrary.authorizationStatus(for: .readWrite))
    }

    public static var isDenied: Bool {
        [.denied, .restricted].contains(PHPhotoLibrary.authorizationStatus(for: .readWrite))
    }

    public static func authorize() async -> Bool {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        return status == .authorized || status == .limited
    }

    /// Das mais novas para as mais antigas: o que acabou de entrar fica guardado primeiro.
    public static func keys(includesScreenshots: Bool) -> [String] {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.includeHiddenAssets = false
        let assets = PHAsset.fetchAssets(with: options)
        var keys: [String] = []
        keys.reserveCapacity(assets.count)
        assets.enumerateObjects { asset, _, _ in
            guard includesScreenshots || !asset.mediaSubtypes.contains(.photoScreenshot) else { return }
            keys.append(key(asset.localIdentifier))
        }
        return keys
    }

    /// O que pode ser limpo. Foto editada fica: só o original é enviado, e a edição se perderia.
    public static func cleanable(before limit: Date?, keepsFavorites: Bool) -> [String] {
        var keys: [String] = []
        PHAsset.fetchAssets(with: nil).enumerateObjects { asset, _, _ in
            let isOldEnough = limit.map { (asset.creationDate ?? .now) < $0 } ?? true
            guard isOldEnough, !asset.hasAdjustments, !(keepsFavorites && asset.isFavorite) else { return }
            keys.append(key(asset.localIdentifier))
        }
        return keys
    }

    /// O próprio macOS pergunta antes e manda para Apagados Recentemente. `false` se a pessoa desistir nessa pergunta.
    public static func delete(_ keys: [String]) async throws -> Bool {
        let identifiers = keys.map { String($0.dropFirst(2)) }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.deleteAssets(PHAsset.fetchAssets(withLocalIdentifiers: identifiers, options: nil))
            }
            return true
        } catch let error as PHPhotosError where error.code == .userCancelled {
            return false
        }
    }

    static func key(_ identifier: String) -> String { "p:\(identifier)" }

    public enum Part: Sendable { case main, livePhotoVideo }

    /// Copia o original para `folder`. `nil` quando a foto já não existe ou não tem essa parte.
    public static func export(_ key: String, part: Part, to folder: URL) async throws -> Original? {
        guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [String(key.dropFirst(2))], options: nil).firstObject,
              let resource = resource(of: asset, part: part) else { return nil }
        let file = folder.appending(path: "\(UUID().uuidString).\((resource.originalFilename as NSString).pathExtension)")
        let options = PHAssetResourceRequestOptions()
        options.isNetworkAccessAllowed = true
        try await PHAssetResourceManager.default().writeData(for: resource, toFile: file, options: options)
        let created = asset.creationDate ?? asset.modificationDate ?? .now
        var info = AssetInfo(name: resource.originalFilename, created: created, modified: asset.modificationDate ?? created)
        info.isFavorite = asset.isFavorite
        return Original(file: file, info: info)
    }

    private static func resource(of asset: PHAsset, part: Part) -> PHAssetResource? {
        let resources = PHAssetResource.assetResources(for: asset)
        let wanted: [PHAssetResourceType] = part == .livePhotoVideo ? [.pairedVideo] : [.photo, .video]
        return resources.first { wanted.contains($0.type) }
    }
}

/// Avisa quando a biblioteca muda. Quem manda é o macOS: nada fica conferindo.
public final class PhotosWatcher: NSObject, PHPhotoLibraryChangeObserver {
    private let changed: @Sendable () -> Void

    public init(_ changed: @escaping @Sendable () -> Void) {
        self.changed = changed
        super.init()
        PHPhotoLibrary.shared().register(self)
    }

    deinit { PHPhotoLibrary.shared().unregisterChangeObserver(self) }

    public func photoLibraryDidChange(_ changeInstance: PHChange) { changed() }
}
