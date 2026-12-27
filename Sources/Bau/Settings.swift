import BauCore
import Foundation

/// O que a pessoa escolheu. Nada pessoal além dos caminhos das pastas e do nome das últimas fotos.
struct Settings {
    private let store = UserDefaults.standard

    var server: String {
        get { store.string(forKey: "galeria") ?? ServerAddress.standard }
        nonmutating set { store.set(newValue, forKey: "galeria") }
    }

    var usesPhotos: Bool {
        get { store.object(forKey: "fotos") as? Bool ?? true }
        nonmutating set { store.set(newValue, forKey: "fotos") }
    }

    var includesScreenshots: Bool {
        get { store.object(forKey: "capturas") as? Bool ?? true }
        nonmutating set { store.set(newValue, forKey: "capturas") }
    }

    var folders: [String] {
        get { store.stringArray(forKey: "pastas") ?? [] }
        nonmutating set { store.set(newValue, forKey: "pastas") }
    }

    var onlyOnPower: Bool {
        get { store.bool(forKey: "tomada") }
        nonmutating set { store.set(newValue, forKey: "tomada") }
    }

    /// Só começa a enviar depois do primeiro "Começar".
    var hasStarted: Bool {
        get { store.bool(forKey: "comecou") }
        nonmutating set { store.set(newValue, forKey: "comecou") }
    }

    var pausedUntil: Date? {
        get { store.object(forKey: "pausa") as? Date }
        nonmutating set { store.set(newValue, forKey: "pausa") }
    }

    var isPaused: Bool { pausedUntil.map { $0 > .now } ?? false }

    var lastRun: Date? {
        get { store.object(forKey: "ultima") as? Date }
        nonmutating set { store.set(newValue, forKey: "ultima") }
    }

    var recent: [Recent] {
        get { store.data(forKey: "recentes").flatMap { try? JSONDecoder().decode([Recent].self, from: $0) } ?? [] }
        nonmutating set { store.set(try? JSONEncoder().encode(newValue), forKey: "recentes") }
    }
}

/// Uma das últimas guardadas, para o painel mostrar.
struct Recent: Codable, Identifiable, Equatable {
    let key: String
    let name: String
    let date: Date
    var id: String { key }
}
