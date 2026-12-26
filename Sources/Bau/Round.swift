import BauCore
import Foundation
import os

/// Envia uma lista, um item de cada vez, e conta para o motor como está indo.
struct Round {
    let engine: Engine
    let sender: Sender
    private let log = Logger(subsystem: "dev.mikaeldavid.bau", category: "envio")

    init(engine: Engine, sender: Sender) {
        self.engine = engine
        self.sender = sender
    }

    func run(_ jobs: [Worklist.Job]) async -> Engine.State {
        guard !jobs.isEmpty else { return .saved }
        var progress = Engine.Progress(total: jobs.count)
        var failures = 0
        do {
            try sender.prepare()
            for job in jobs {
                try Task.checkCancellation()
                progress.fraction = 0
                engine.state = .sending(progress)
                if try await !attempt(job) { failures += 1 }
                progress.done += 1
            }
        } catch BauError.offline {
            return .waiting(.offline)
        } catch BauError.unauthorized {
            return .waiting(.key)
        } catch {
            log.error("rodada parou: \(error.localizedDescription, privacy: .public)")
            return .waiting(.someFailed(jobs.count - progress.done))
        }
        return failures > 0 ? .waiting(.someFailed(failures)) : .saved
    }

    /// `false` quando este item falhou e fica para a próxima rodada; erro que vale para todos sobe.
    private func attempt(_ job: Worklist.Job) async throws -> Bool {
        do {
            if let sent = try await send(job) {
                try await engine.ledger.add(job.key, sent.receipt)
                engine.remember(Recent(key: job.key, name: sent.name, date: .now))
            }
        } catch BauError.refused(let status) {
            log.notice("a galeria recusou um item: \(status)")
            try await engine.ledger.add(job.key, .refused)
        } catch let error where !Self.stopsEverything(error) {
            log.error("item ficou para depois: \(error.localizedDescription, privacy: .public)")
            return false
        }
        return true
    }

    private func send(_ job: Worklist.Job) async throws -> Sender.Sent? {
        let progress = UploadProgress { [weak engine] fraction in Task { @MainActor in engine?.report(fraction) } }
        return switch job {
        case .photo(let key): try await sender.send(photo: key, progress: progress)
        case .file(let item): try await sender.send(file: item, progress: progress)
        }
    }

    private static func stopsEverything(_ error: Error) -> Bool {
        error is CancellationError || Task.isCancelled || error as? BauError == .offline || error as? BauError == .unauthorized
    }
}

extension Engine {
    func report(_ fraction: Double) {
        guard case .sending(var progress) = state, fraction - progress.fraction > 0.02 else { return }
        progress.fraction = fraction
        state = .sending(progress)
    }
}
