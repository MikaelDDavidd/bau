import Foundation

/// Conversa com o Immich no endereço que a pessoa informou (o padrão é o próprio Mac, para quem usa túnel).
public struct GalleryClient: Sendable {
    /// Enviar e ver o espaço livre. Com esta chave ninguém vê, baixa ou apaga foto.
    static let permissions = ["asset.upload", "server.storage"]

    private let base: URL
    private let session: URLSession
    private let key: String

    public init(key: String = "", base: URL = GalleryClient.home, session: URLSession? = nil) {
        self.key = key
        self.base = base
        self.session = session ?? Self.makeSession()
    }

    public static var home: URL {
        var parts = URLComponents()
        parts.scheme = "http"
        parts.host = "127.0.0.1"
        parts.port = 2283
        return parts.url ?? URL(filePath: "/")
    }

    private static func makeSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.httpShouldSetCookies = false
        config.urlCache = nil
        config.timeoutIntervalForRequest = 90 // a galeria pode estar dormindo
        config.timeoutIntervalForResource = 6 * 3600
        config.httpMaximumConnectionsPerHost = 1
        return URLSession(configuration: config)
    }

    // MARK: entrar

    /// Entra, cria uma chave que só envia e sai. A senha não é guardada em lugar nenhum.
    public func createKey(email: String, password: String, device: String) async throws -> String {
        let login: Login
        do {
            login = try await post("auth/login", ["email": email, "password": password])
        } catch BauError.unauthorized, BauError.refused {
            throw BauError.wrongLogin
        }
        let bearer = "Bearer \(login.accessToken)"
        let created: NewKey = try await post("api-keys", KeyRequest(name: "Baú em \(device)", permissions: Self.permissions), auth: bearer)
        _ = try? await send(request("auth/logout", auth: bearer))
        return created.secret
    }

    // MARK: enviar

    /// Das impressões digitais dadas, as que a galeria tem e não estão na lixeira dela.
    public func kept(_ checksums: [Data]) async throws -> Set<Data> {
        let results = try await check(checksums)
        return Set(results.filter { $0.action == "reject" && $0.assetId != nil && $0.isTrashed == false }.compactMap { item in
            Int(item.id).flatMap { checksums.indices.contains($0) ? checksums[$0] : nil }
        })
    }

    public func freeSpace() async throws -> Int64 {
        var request = request("server/storage")
        request.httpMethod = "GET"
        return try JSONDecoder().decode(Storage.self, from: try await send(request)).diskAvailableRaw
    }

    /// O id do arquivo na galeria, se ele já estiver lá.
    public func existing(_ checksum: Data) async throws -> String? {
        guard let result = try await check([checksum]).first, result.action == "reject" else { return nil }
        guard let id = result.assetId else { throw BauError.refused(415) }
        return id
    }

    /// Manda direto do disco e devolve o id. A galeria confere o conteúdo pelo `checksum`.
    public func upload(_ file: URL, info: AssetInfo, checksum: Data, progress: UploadProgress? = nil) async throws -> String {
        var request = request("uploads")
        request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        request.setValue(info.header, forHTTPHeaderField: "x-immich-asset-data")
        request.setValue("sha=:\(checksum.base64EncodedString()):", forHTTPHeaderField: "Repr-Digest")
        let (data, response) = try await Self.translating { try await session.upload(for: request, fromFile: file, delegate: progress) }
        try Self.validate(response)
        return try JSONDecoder().decode(Uploaded.self, from: data).id
    }

    private func check(_ checksums: [Data]) async throws -> [CheckReply.Item] {
        let items = checksums.enumerated().map { CheckRequest.Item(id: String($0.offset), checksum: $0.element.base64EncodedString()) }
        let reply: CheckReply = try await post("assets/bulk-upload-check", CheckRequest(assets: items))
        return reply.results
    }

    // MARK: peças

    private func request(_ path: String, auth: String? = nil) -> URLRequest {
        var request = URLRequest(url: base.appending(path: "api/\(path)"))
        request.httpMethod = "POST"
        if let auth {
            request.setValue(auth, forHTTPHeaderField: "Authorization")
        } else if !key.isEmpty {
            request.setValue(key, forHTTPHeaderField: "x-api-key")
        }
        return request
    }

    private func post<Reply: Decodable>(_ path: String, _ body: some Encodable, auth: String? = nil) async throws -> Reply {
        var request = request(path, auth: auth)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        return try JSONDecoder().decode(Reply.self, from: try await send(request))
    }

    private func send(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await Self.translating { try await session.data(for: request) }
        try Self.validate(response)
        return data
    }

    private static func translating<Value>(_ work: () async throws -> Value) async throws -> Value {
        do {
            return try await work()
        } catch let error as URLError where error.code != .cancelled {
            throw BauError.offline
        }
    }

    static func validate(_ response: URLResponse) throws {
        guard let status = (response as? HTTPURLResponse)?.statusCode else { throw BauError.offline }
        switch status {
        case 200..<300: return
        case 401, 403: throw BauError.unauthorized
        case 400, 413, 415, 422: throw BauError.refused(status)
        case 502, 503, 504: throw BauError.offline
        default: throw BauError.server(status)
        }
    }
}

private struct Login: Decodable { let accessToken: String }
private struct NewKey: Decodable { let secret: String }
private struct KeyRequest: Encodable { let name: String, permissions: [String] }
private struct Storage: Decodable { let diskAvailableRaw: Int64 }
private struct Uploaded: Decodable { let id: String }

private struct CheckRequest: Encodable {
    struct Item: Encodable { let id, checksum: String }
    let assets: [Item]
}

private struct CheckReply: Decodable {
    struct Item: Decodable { let id, action: String, assetId: String?, isTrashed: Bool? }
    let results: [Item]
}

/// Avisa a fração enviada do arquivo atual.
public final class UploadProgress: NSObject, URLSessionTaskDelegate {
    private let report: @Sendable (Double) -> Void

    public init(_ report: @escaping @Sendable (Double) -> Void) { self.report = report }

    // swiftlint:disable:next function_parameter_count
    public func urlSession(
        _ session: URLSession, task: URLSessionTask, didSendBodyData sent: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64
    ) {
        guard totalBytesExpectedToSend > 0 else { return }
        report(Double(totalBytesSent) / Double(totalBytesExpectedToSend))
    }
}
