import Foundation

/// Internet Archive: ملايين الملفات الصوتية والفيديو المفتوحة، بدون مفتاح API.
enum ArchiveAPI {
    struct Flex: Decodable {
        let value: String
        init(from d: Decoder) throws {
            let c = try d.singleValueContainer()
            if let s = try? c.decode(String.self) { value = s }
            else if let a = try? c.decode([String].self) { value = a.first ?? "" }
            else { value = "" }
        }
    }
    struct SearchResp: Decodable {
        let response: Body
        struct Body: Decodable { let docs: [Doc] }
    }
    struct Doc: Decodable {
        let identifier: String
        let title: Flex?
        let creator: Flex?
        let mediatype: String?
    }
    struct Meta: Decodable {
        let files: [File]?
        struct File: Decodable {
            let name: String
            let length: Flex?
        }
    }

    static func search(_ q: String) async throws -> [Track] {
        var c = URLComponents(string: "https://archive.org/advancedsearch.php")!
        c.queryItems = [
            URLQueryItem(name: "q", value: "(\(q)) AND mediatype:(audio OR movies)"),
            URLQueryItem(name: "fl[]", value: "identifier"),
            URLQueryItem(name: "fl[]", value: "title"),
            URLQueryItem(name: "fl[]", value: "creator"),
            URLQueryItem(name: "fl[]", value: "mediatype"),
            URLQueryItem(name: "sort[]", value: "downloads desc"),
            URLQueryItem(name: "rows", value: "12"),
            URLQueryItem(name: "output", value: "json")
        ]
        var req = URLRequest(url: c.url!)
        req.timeoutInterval = 15
        let (data, _) = try await URLSession.shared.data(for: req)
        let docs = try JSONDecoder().decode(SearchResp.self, from: data).response.docs

        return await withTaskGroup(of: (Int, Track?).self) { group in
            for (i, d) in docs.enumerated() {
                group.addTask { (i, await resolve(d)) }
            }
            var out: [(Int, Track)] = []
            for await (i, t) in group { if let t { out.append((i, t)) } }
            return out.sorted { $0.0 < $1.0 }.map { $0.1 }
        }
    }

    private static func resolve(_ d: Doc) async -> Track? {
        guard let url = URL(string: "https://archive.org/metadata/\(d.identifier)"),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let meta = try? JSONDecoder().decode(Meta.self, from: data),
              let files = meta.files else { return nil }
        let isVideo = d.mediatype == "movies"
        let wanted = isVideo ? [".mp4"] : [".mp3", ".m4a"]
        guard let f = files.first(where: { file in
            wanted.contains { file.name.lowercased().hasSuffix($0) }
        }) else { return nil }
        guard let enc = f.name.addingPathComponent else { return nil }
        return Track(id: "ia-\(d.identifier)",
                     title: d.title?.value.isEmpty == false ? d.title!.value : d.identifier,
                     artist: d.creator?.value.isEmpty == false ? d.creator!.value : "Internet Archive",
                     artworkURL: "https://archive.org/services/img/\(d.identifier)",
                     duration: Double(f.length?.value ?? "") ?? 0,
                     streamURL: "https://archive.org/download/\(d.identifier)/\(enc)",
                     isVideo: isVideo)
    }
}

private extension String {
    var addingPathComponent: String? {
        addingPercentEncoding(withAllowedCharacters: .urlPathAllowed)
    }
}
