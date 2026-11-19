import Foundation

/// Jamendo: موسيقى مرخّصة، أغانٍ كاملة، بدون إعلانات.
enum JamendoAPI {
    static let clientID = "efd8b018def0f197fbd7ed1f3eaed96b"

    struct Resp: Decodable { let results: [Item] }
    struct Item: Decodable {
        let id: String
        let name: String
        let artist_name: String
        let duration: Int?
        let image: String?
        let audio: String
    }

    static func search(_ q: String) async throws -> [Track] {
        try await fetch([URLQueryItem(name: "search", value: q)])
    }

    static func trending() async throws -> [Track] {
        try await fetch([URLQueryItem(name: "order", value: "popularity_week")])
    }

    private static func fetch(_ extra: [URLQueryItem]) async throws -> [Track] {
        guard !clientID.contains("ضع") else {
            throw NSError(domain: "Jamendo", code: 0,
                          userInfo: [NSLocalizedDescriptionKey: "مفتاح Jamendo غير مضاف"])
        }
        var c = URLComponents(string: "https://api.jamendo.com/v3.0/tracks/")!
        c.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "limit", value: "30"),
            URLQueryItem(name: "audioformat", value: "mp32")
        ] + extra
        var req = URLRequest(url: c.url!)
        req.timeoutInterval = 15
        let (data, resp) = try await URLSession.shared.data(for: req)
        if let h = resp as? HTTPURLResponse, h.statusCode != 200 {
            throw NSError(domain: "Jamendo", code: h.statusCode,
                          userInfo: [NSLocalizedDescriptionKey: "Jamendo HTTP \(h.statusCode)"])
        }
        let items = try JSONDecoder().decode(Resp.self, from: data).results
        return items.map {
            Track(id: "jm-\($0.id)",
                  title: $0.name,
                  artist: $0.artist_name,
                  artworkURL: $0.image,
                  duration: Double($0.duration ?? 0),
                  streamURL: $0.audio)
        }
    }
}
