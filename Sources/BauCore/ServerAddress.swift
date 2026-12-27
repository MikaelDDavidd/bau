import Foundation

/// O endereço da galeria, do jeito que a pessoa digita.
public enum ServerAddress {
    public static let standard = "127.0.0.1:2283"

    /// `nil` quando não dá para usar. Sem criptografia só dentro de casa, numa VPN ou no próprio Mac.
    public static func parse(_ typed: String) -> URL? {
        let text = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasScheme = text.contains("://")
        guard var parts = URLComponents(string: hasScheme ? text : "https://\(text)"),
              let host = parts.host, !host.isEmpty, parts.user == nil, parts.password == nil else { return nil }
        if !hasScheme, isNear(host) { parts.scheme = "http" }
        guard parts.scheme == "https" || (parts.scheme == "http" && isNear(host)) else { return nil }
        var path = parts.path
        while path.hasSuffix("/") { path.removeLast() }
        if path.hasSuffix("/api") { path.removeLast(4) }
        parts.path = path
        parts.query = nil
        parts.fragment = nil
        return parts.url
    }

    /// Este Mac, a rede de casa ou o Tailscale.
    private static func isNear(_ host: String) -> Bool {
        if host == "[::1]" || host == "::1" || host.hasSuffix(".local") { return true }
        let numbers = host.split(separator: ".").compactMap { UInt8($0) }
        guard numbers.count == 4 else { return !host.contains(".") && !host.contains(":") }
        return switch (numbers[0], numbers[1]) {
        case (127, _), (10, _), (192, 168): true
        case (172, 16...31), (100, 64...127): true
        default: false
        }
    }
}
