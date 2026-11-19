import Foundation

/// Audius: موسيقى مستقلة مجانية. نجرّب أكثر من خادم تلقائياً.
enum AudiusAPI {
    static let hosts = ["https://discoveryprovider.audius.co", "https://api.audius.co"]
    static let app = "ICERFMusic"

    struct Resp: Decodable { let data: [Item] }
    struct Item: Decodable {
        let id: String
        let title: String
        let duration: Double?
        let user: User
        let artwork: Artwork?
        struct User: Decodable { let name: String }
        struct Artwork: Decodable {
            let large: String?
            enum CodingKeys: String, CodingKey { case large = "480x480" }
        }
    }

    private static func fetch(_ path: String, _ query: [URLQueryItem]) async throws -> [Track] {
        var lastError: Error = URLError(.badServerResponse)
        for host in hosts {
            do {
                var c = URLComponents(string: host + "/v1" + path)!
                c.queryItems = query + [URLQueryItem(name: "app_name", value: app)]
                var req = URLRequest(url: c.url!)
                req.timeoutInterval = 15
                let (data, resp) = try await URLSession.shared.data(for: req)
                if let h = resp as? HTTPURLResponse, h.statusCode != 200 {
                    throw NSError(domain: "Audius", code: h.statusCode,
                                  userInfo: [NSLocalizedDescriptionKey: "Audius HTTP \(h.statusCode)"])
                }
                let items = try JSONDecoder().decode(Resp.self, from: data).data
                return items.map {
                    Track(id: $0.id,
                          title: $0.title,
                          artist: $0.user.name,
                          artworkURL: $0.artwork?.large,
                          duration: $0.duration ?? 0,
                          streamURL: "\(host)/v1/tracks/\($0.id)/stream?app_name=\(app)")
                }
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    static func search(_ q: String) async throws -> [Track] {
        try await fetch("/tracks/search", [URLQueryItem(name: "query", value: q)])
    }

    static func trending() async throws -> [Track] {
        try await fetch("/tracks/trending", [])
    }
}
