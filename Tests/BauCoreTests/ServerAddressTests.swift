import Testing
@testable import BauCore

@Suite struct ServerAddressTests {
    @Test(arguments: [
        ("127.0.0.1:2283", "http://127.0.0.1:2283"),
        (" 192.168.0.10:2283/ ", "http://192.168.0.10:2283"),
        ("172.20.1.5:2283", "http://172.20.1.5:2283"),
        ("100.101.102.103:2283", "http://100.101.102.103:2283"),
        ("nas.local:2283", "http://nas.local:2283"),
        ("servidor:2283", "http://servidor:2283"),
        ("fotos.exemplo.com", "https://fotos.exemplo.com"),
        ("https://fotos.exemplo.com/immich/api", "https://fotos.exemplo.com/immich"),
        ("http://localhost:2283/api/", "http://localhost:2283")
    ])
    func accepts(typed: String, expected: String) {
        #expect(ServerAddress.parse(typed)?.absoluteString == expected)
    }

    /// Senha nunca viaja sem criptografia para fora de casa.
    @Test(arguments: [
        "", "   ", "http://fotos.exemplo.com", "http://8.8.8.8:2283", "http://172.32.0.1", "ftp://nas.local",
        "https://usuario:senha@fotos.exemplo.com", "https://"
    ])
    func refuses(typed: String) {
        #expect(ServerAddress.parse(typed) == nil)
    }
}
