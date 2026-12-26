import BauCore
import Foundation

/// Onde o app guarda as coisas dele. A versão de desenvolvimento usa outros nomes e outra galeria, para nunca tocar na de verdade.
enum Place {
    #if DEBUG
    static let name = "BauTeste"
    static let gallery = ProcessInfo.processInfo.environment["BAU_TESTE_URL"].flatMap(URL.init(string:)) ?? URL(filePath: "/")
    #else
    static let name = "Bau"
    static let gallery = GalleryClient.home
    #endif

    static let ledger = URL.applicationSupportDirectory.appending(path: "\(name)/guardados.txt")
    static let work = URL.temporaryDirectory.appending(path: name)
    static let keychain = "dev.mikaeldavid.\(name.lowercased())"
}
