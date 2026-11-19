import Foundation

/// مصدر قانوني ومجاني للموسيقى: Audius (https://audius.org)
enum AudiusAPI {
    static let base = "https://api.audius.co/v1"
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

    private static func convert(_ items: [Item]) -> [Track] {
        items.map {
            Track(id: $0.id,
                  title: $0.title,
                  artist: $0.user.name,
                  artworkURL: $0.artwork?.large,
                  duration: $0.duration ?? 0,
                  streamURL: "\(base)/tracks/\($0.id)/stream?app_name=\(app)")
        }
    }

    private static func fetch(_ path: String, _ query: [URLQueryItem]) async throws -> [Track] {
        var c = URLComponents(string: base + path)!
        c.queryItems = query + [URLQueryItem(name: "app_name", value: app)]
        let (data, _) = try await URLSession.shared.data(from: c.url!)
        return convert(try JSONDecoder().decode(Resp.self, from: data).data)
    }

    static func search(_ q: String) async throws -> [Track] {
        try await fetch("/tracks/search", [URLQueryItem(name: "query", value: q)])
    }

    static func trending() async throws -> [Track] {
        try await fetch("/tracks/trending", [])
    }
}
