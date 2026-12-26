import BauCore
import Foundation

/// O que falta enviar nesta rodada.
struct Worklist: Sendable {
    enum Job: Sendable {
        case photo(String)
        case file(FolderSource.Item)

        nonisolated var key: String {
            switch self {
            case .photo(let key): key
            case .file(let item): item.key
            }
        }
    }

    struct Scope: Sendable {
        var usesPhotos = false
        var includesScreenshots = true
        var folders: [String] = []
        /// Arrastados para o ícone: valem uma vez e vão na frente.
        var dropped: [URL] = []
    }

    let jobs: [Job]

    /// Fora da tela: varrer pasta grande não pode travar o menu.
    @concurrent nonisolated static func pending(_ scope: Scope, ledger: Ledger) async -> Worklist {
        var files = scope.dropped.flatMap { url in
            url.hasDirectoryPath ? FolderSource.items(in: url) : FolderSource.item(at: url).map { [$0] } ?? []
        }
        var seen = Set(files.map(\.key))
        for folder in scope.folders {
            files += FolderSource.items(in: URL(filePath: folder)).filter {
                (scope.includesScreenshots || !FolderSource.isScreenshot($0.url)) && seen.insert($0.key).inserted
            }
        }
        let missing = Set(await ledger.missing(from: files.map(\.key)))
        var jobs = files.filter { missing.contains($0.key) }.map(Job.file)
        if scope.usesPhotos {
            jobs += await ledger.missing(from: PhotosSource.keys(includesScreenshots: scope.includesScreenshots)).map(Job.photo)
        }
        return Worklist(jobs: jobs)
    }
}
