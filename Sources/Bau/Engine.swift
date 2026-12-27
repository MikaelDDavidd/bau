import AppKit
import BauCore
import Observation

/// Decide quando enviar. Parado, só espera avisos do macOS: nenhum relógio fica conferindo nada.
@Observable
final class Engine {
    enum State: Equatable {
        case needsLogin, ready, scanning, saved, paused
        case sending(Progress)
        case waiting(Problem)
    }

    struct Progress: Equatable {
        var done = 0
        var total = 0
        var fraction = 0.0
        var overall: Double { total == 0 ? 0 : (Double(done) + fraction) / Double(total) }
    }

    enum Problem: Equatable { case offline, key, photosDenied, battery, someFailed(Int) }

    var state: State = .needsLogin { didSet { if state != oldValue { onChange?() } } }
    private(set) var refused = 0
    private(set) var recent: [Recent]
    private(set) var freeSpace: Int64?
    @ObservationIgnored var onChange: (() -> Void)?

    let settings = Settings()
    private(set) var ledger: Ledger
    @ObservationIgnored private(set) var key: String?
    @ObservationIgnored private var run: Task<Void, Never>?
    @ObservationIgnored private var wakeUp: Task<Void, Never>?
    @ObservationIgnored private var changedMeanwhile = false
    @ObservationIgnored private var dropped: [URL] = []
    @ObservationIgnored private var watchers: [AnyObject] = []
    @ObservationIgnored private var power: PowerMonitor?

    var client: GalleryClient? { key.map { GalleryClient(key: $0, base: Place.gallery(settings.server)) } }
    private var isAllowed: Bool { settings.hasStarted && !settings.isPaused }
    private var needsPower: Bool {
        !PowerMonitor.isOnPower && (settings.onlyOnPower || ProcessInfo.processInfo.isLowPowerModeEnabled)
    }

    init() {
        recent = settings.recent
        ledger = Ledger(file: Place.ledger(settings.server))
    }

    // MARK: vida do app

    func start() {
        key = KeyStore.read()
        if power == nil { power = PowerMonitor { [weak self] in self?.powerChanged() } }
        guard key != nil else { return state = .needsLogin }
        guard settings.hasStarted else { return state = .ready }
        if let until = settings.pausedUntil, until > .now { return hold(until: until) }
        watch()
        state = .saved
        sync(after: 5)
    }

    /// O endereço só muda aqui, fora da conta: a chave de uma galeria nunca é mandada para outra.
    func login(server: String, email: String, password: String) async throws {
        guard ServerAddress.parse(server) != nil else { throw BauError.wrongAddress }
        let device = Host.current().localizedName ?? "Mac"
        let new = try await GalleryClient(base: Place.gallery(server)).createKey(email: email, password: password, device: device)
        guard KeyStore.save(new) else { throw BauError.server(0) }
        settings.server = server.trimmingCharacters(in: .whitespacesAndNewlines)
        ledger = Ledger(file: Place.ledger(server))
        start()
        await panelOpened()
    }

    func logout() {
        halt()
        KeyStore.delete()
        key = nil
        state = .needsLogin
    }

    // MARK: botões

    func begin() {
        settings.hasStarted = true
        settings.pausedUntil = nil
        watch()
        sync()
    }

    func pause(until date: Date) {
        settings.pausedUntil = date
        halt()
        hold(until: date)
    }

    /// Manda o que foi arrastado, mesmo com o envio pausado: foi um pedido na hora.
    func send(dropped urls: [URL]) {
        guard key != nil else { return }
        dropped += urls
        sync()
    }

    /// Mudou a escolha de fotos, pastas ou tomada.
    func settingsChanged() {
        guard isAllowed, key != nil else { return }
        halt()
        watch()
        sync(after: 1)
    }

    /// O painel abriu: atualiza o que só interessa com ele na tela.
    func panelOpened() async {
        refused = await ledger.refusedCount()
        if run == nil { await ledger.release() }
        if case .waiting = state { sync() }
        freeSpace = try? await client?.freeSpace()
    }

    // MARK: quando enviar

    /// Junta avisos que chegam em rajada. Com uma rodada em curso, anota para olhar de novo no fim.
    func sync(after seconds: Double = 0) {
        guard key != nil, isAllowed || !dropped.isEmpty else { return }
        if run != nil { return changedMeanwhile = true }
        schedule(after: seconds) { $0.launch() }
    }

    private func schedule(after seconds: Double, _ action: @escaping (Engine) -> Void) {
        wakeUp?.cancel()
        wakeUp = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds), tolerance: .seconds(seconds / 4))
            guard !Task.isCancelled, let self else { return }
            wakeUp = nil
            action(self)
        }
    }

    private func hold(until date: Date) {
        state = .paused
        guard date != .distantFuture else { return }
        schedule(after: max(1, date.timeIntervalSinceNow)) { $0.begin() }
    }

    private func halt() {
        run?.cancel()
        wakeUp?.cancel()
        (run, wakeUp) = (nil, nil)
        watchers = []
    }

    private func powerChanged() {
        guard isAllowed, dropped.isEmpty else { return }
        if needsPower, run != nil {
            halt()
            watch()
            state = .waiting(.battery)
        } else if state == .waiting(.battery), !needsPower {
            sync(after: 5)
        }
    }

    private func watch() {
        let changed: @Sendable () -> Void = { [weak self] in Task { @MainActor in self?.sync(after: 20) } }
        watchers = []
        if settings.usesPhotos, PhotosSource.isAuthorized { watchers.append(PhotosWatcher(changed)) }
        if let folders = FolderWatcher(settings.folders, changed: changed) { watchers.append(folders) }
    }

    // MARK: uma rodada

    private func launch() {
        changedMeanwhile = false
        run = Task { [weak self] in
            guard let self else { return }
            let result = await round()
            guard !Task.isCancelled else { return }
            run = nil
            finish(result)
        }
    }

    private func finish(_ result: State) {
        state = settings.isPaused ? .paused : result
        if case .waiting(let problem) = result {
            // Sem o PC tenta de novo em 15 min; item que falhou, em 2 h. Acordar o Mac ou abrir o painel antecipa.
            if problem == .offline { sync(after: 15 * 60) }
            if case .someFailed = problem { sync(after: 2 * 3600) }
        } else if changedMeanwhile {
            sync(after: dropped.isEmpty ? 20 : 0)
        }
    }

    private func round() async -> State {
        guard let client else { return .needsLogin }
        var scope = Worklist.Scope(dropped: dropped)
        dropped = []
        if isAllowed {
            if needsPower, scope.dropped.isEmpty { return .waiting(.battery) }
            if settings.usesPhotos, !PhotosSource.isAuthorized {
                guard await PhotosSource.authorize() else { return .waiting(.photosDenied) }
                watch()
            }
            scope.usesPhotos = settings.usesPhotos
            scope.includesScreenshots = settings.includesScreenshots
            scope.folders = settings.folders
        }
        guard !Task.isCancelled else { return state }
        state = .scanning
        let activity = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "Enviando fotos")
        defer { ProcessInfo.processInfo.endActivity(activity) }
        let work = await Worklist.pending(scope, ledger: ledger)
        let round = Round(engine: self, sender: Sender(client: client, folder: Place.work))
        let result = await round.run(work.jobs)
        await ledger.release()
        if result == .waiting(.offline) { dropped = scope.dropped + dropped }
        if result == .saved, !Task.isCancelled { settings.lastRun = .now }
        return result
    }

    func remember(_ item: Recent) {
        recent = Array(([item] + recent.filter { $0.key != item.key }).prefix(4))
        settings.recent = recent
    }

    func forget(_ keys: Set<String>) {
        recent.removeAll { keys.contains($0.key) }
        settings.recent = recent
    }
}
