import Foundation

public enum BauError: Error, Equatable {
    /// O Home PC não respondeu: desligado, fora de casa ou com a galeria pausada.
    case offline
    /// A chave deixou de valer.
    case unauthorized
    case wrongLogin
    /// A galeria não aceita este arquivo.
    case refused(Int)
    case server(Int)
}
