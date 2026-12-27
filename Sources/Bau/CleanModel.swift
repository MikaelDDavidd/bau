import BauCore
import Foundation
import Observation

/// A limpeza do Mac. Só roda quando a pessoa manda, e cada item é conferido na galeria na hora.
@Observable
final class CleanModel {
    enum Phase: Equatable {
        case loading, ready, checking
        case done(CleanPlan, skipped: Int)
        case failed(String)
    }

    enum Age: String, CaseIterable, Identifiable {
        case all = "De qualquer data"
        case month = "Com mais de 30 dias"
        case year = "Com mais de 1 ano"

        var id: Self { self }
        var limit: Date? {
            switch self {
            case .all: nil
            case .month: Calendar.current.date(byAdding: .day, value: -30, to: .now)
            case .year: Calendar.current.date(byAdding: .year, value: -1, to: .now)
            }
        }
    }

    struct Group: Identifiable {
        /// Vazio para o app Fotos; o caminho, para uma pasta.
        let id: String
        let plan: CleanPlan
        var isOn: Bool
    }

    private(set) var phase = Phase.loading
    var groups: [Group] = []
    var age = Age.month
    var keepsFavorites = true
    private let engine: Engine
    @ObservationIgnored private var work: Task<Void, Never>?

    init(engine: Engine) { self.engine = engine }

    var selected: CleanPlan { CleanPlan(entries: groups.filter(\.isOn).flatMap(\.plan.entries)) }

    func load() async {
        phase = .loading
        let chosen = Dictionary(uniqueKeysWithValues: groups.map { ($0.id, $0.isOn) })
        let receipts = await engine.ledger.receipts()
        let filter = Filter(folders: engine.settings.folders, limit: age.limit, keepsFavorites: keepsFavorites)
        let plans = await Self.plans(receipts, filter)
        guard !Task.isCancelled else { return }
        // Pasta começa desligada: nela pode haver arquivo em uso.
        groups = plans.map { Group(id: $0.id, plan: $0.plan, isOn: chosen[$0.id] ?? $0.id.isEmpty) }
        phase = .ready
    }

    private struct Filter: Sendable {
        let folders: [String]
        let limit: Date?
        let keepsFavorites: Bool
    }

    @concurrent nonisolated private static func plans(
        _ receipts: [String: Receipt], _ filter: Filter
    ) async -> [(id: String, plan: CleanPlan)] {
        var plans: [(id: String, plan: CleanPlan)] = []
        if PhotosSource.isAuthorized {
            let entries = PhotosSource.cleanable(before: filter.limit, keepsFavorites: filter.keepsFavorites).compactMap { key in
                receipts[key].map { CleanPlan.Entry(key: key, receipt: $0, url: nil) }
            }
            plans.append(("", CleanPlan(entries: entries)))
        }
        var seen: Set<String> = []
        for folder in filter.folders {
            let entries = FolderSource.items(in: URL(filePath: folder)).compactMap { item -> CleanPlan.Entry? in
                guard filter.limit.map({ item.info.created < $0 }) ?? true, seen.insert(item.key).inserted else { return nil }
                return receipts[item.key].map { CleanPlan.Entry(key: item.key, receipt: $0, url: item.url) }
            }
            plans.append((folder, CleanPlan(entries: entries)))
        }
        return plans.filter { !$0.plan.isEmpty }
    }

    func clean() {
        guard let client = engine.client, phase == .ready else { return }
        phase = .checking
        work = Task {
            do {
                phase = try await run(selected, Cleaner(client: client))
            } catch is CancellationError {
                phase = .ready
            } catch BauError.offline {
                phase = .failed("O servidor não respondeu, então nada foi apagado.")
            } catch {
                phase = .failed("Não deu para conferir ou apagar tudo. O que saiu está no Lixo ou em Apagados Recentemente.")
            }
        }
    }

    func cancel() { work?.cancel() }

    private func run(_ plan: CleanPlan, _ cleaner: Cleaner) async throws -> Phase {
        let safe = try await cleaner.confirmed(plan)
        try Task.checkCancellation()
        let photos = safe.entries.filter { $0.url == nil }
        var gone = try await cleaner.trash(CleanPlan(entries: safe.entries.filter { $0.url != nil })).entries
        if !photos.isEmpty, try await PhotosSource.delete(photos.map(\.key)) { gone += photos }
        engine.forget(Set(gone.map(\.key)))
        return .done(CleanPlan(entries: gone), skipped: plan.count - gone.count)
    }
}
