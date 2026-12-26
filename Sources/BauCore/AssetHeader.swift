import Foundation

/// O que a galeria precisa saber de um arquivo, no formato de cabeçalho estruturado (RFC 9651) que o Immich 4 lê.
public struct AssetInfo: Sendable, Equatable {
    public var name: String
    public var created: Date
    public var modified: Date
    public var isFavorite = false
    /// Vídeo de uma Live Photo: entra escondido, porque quem aparece é a foto.
    public var isHidden = false
    public var livePhotoVideoID: String?

    public init(name: String, created: Date, modified: Date) {
        self.name = name
        self.created = created
        self.modified = modified
    }

    public var header: String {
        var parts = [
            "original-file-name=\(Self.displayString(name))",
            "file-created-at=\"\(created.ISO8601Format())\"",
            "file-modified-at=\"\(modified.ISO8601Format())\""
        ]
        if isFavorite { parts.append("is-favorite=?1") }
        if isHidden { parts.append("visibility=\"hidden\"") }
        if let livePhotoVideoID { parts.append("live-photo-video-id=\"\(livePhotoVideoID)\"") }
        return parts.joined(separator: ", ")
    }

    /// Nome com acento, aspas ou emoji não cabe num cabeçalho comum: cada byte fora do ASCII visível vira `%xx`.
    static func displayString(_ text: String) -> String {
        let escaped = text.precomposedStringWithCanonicalMapping.utf8.map { byte -> String in
            let isPlain = (0x20...0x7E).contains(byte) && byte != UInt8(ascii: "%") && byte != UInt8(ascii: "\"")
            return isPlain ? String(UnicodeScalar(byte)) : "%" + (byte < 16 ? "0" : "") + String(byte, radix: 16)
        }
        return "%\"\(escaped.joined())\""
    }
}
