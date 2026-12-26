import CryptoKit
import Foundation

/// SHA-1 é o que a galeria usa para reconhecer foto repetida; aqui não protege nada, só identifica.
public enum Checksum {
    private static let chunk = 1 << 20

    /// Lê aos pedaços: um vídeo de vários GB não passa inteiro pela memória.
    public static func sha1(of file: URL) throws -> Data {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var hash = Insecure.SHA1()
        while try autoreleasepool(invoking: {
            guard let data = try handle.read(upToCount: chunk), !data.isEmpty else { return false }
            hash.update(data: data)
            return true
        }) {}
        return Data(hash.finalize())
    }
}
