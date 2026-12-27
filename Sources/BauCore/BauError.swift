import Foundation

public enum BauError: Error, Equatable {
    /// O servidor não respondeu: desligado, fora de alcance ou com a galeria pausada.
    case offline
    /// Endereço que não dá para usar, ou sem criptografia fora da rede de casa.
    case wrongAddress
    /// A chave deixou de valer.
    case unauthorized
    case wrongLogin
    /// A galeria não aceita este arquivo.
    case refused(Int)
    case server(Int)
}
