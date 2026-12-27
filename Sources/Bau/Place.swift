import BauCore
import Foundation

/// Onde o app guarda as coisas dele. A versão de desenvolvimento usa outros nomes e outra galeria, para nunca tocar na de verdade.
enum Place {
    #if DEBUG
    static let name = "BauTeste"
    private static let test = ProcessInfo.processInfo.environment["BAU_TESTE_URL"].flatMap(URL.init(string:))
    static func gallery(_: String) -> URL { test ?? URL(filePath: "/") }
    #else
    static let name = "Bau"
    static func gallery(_ address: String) -> URL { ServerAddress.parse(address) ?? GalleryClient.home }
    #endif

    /// Um registro por galeria: o que foi enviado para uma não conta como enviado para outra.
    static func ledger(_ address: String) -> URL {
        let server = ServerAddress.parse(address) ?? GalleryClient.home
        let suffix = server == GalleryClient.home ? "" : "-" + server.absoluteString.replacing(/[^A-Za-z0-9]+/, with: "-")
        return URL.applicationSupportDirectory.appending(path: "\(name)/guardados\(suffix).txt")
    }

    static let work = URL.temporaryDirectory.appending(path: name)
    static let keychain = "dev.mikaeldavid.\(name.lowercased())"
}
