import Foundation

/// بحث موحّد في كل المصادر. يفشل فقط إذا فشلت كلها، ويعرض الأسباب.
enum MusicSearch {
    static func search(_ q: String) async throws -> [Track] {
        async let a = capture { try await JamendoAPI.search(q) }
        async let b = capture { try await AudiusAPI.search(q) }
        async let c = capture { try await ArchiveAPI.search(q) }
        let results = await [a, b, c]

        var lists: [[Track]] = []
        var errors: [String] = []
        for r in results {
            switch r {
            case .success(let t): lists.append(t)
            case .failure(let e): errors.append(e.localizedDescription)
            }
        }

        if errors.count == results.count {
            throw NSError(domain: "Search", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: errors.joined(separator: " | ")])
        }

        // دمج متناوب بين المصادر
        var out: [Track] = []
        for i in 0..<(lists.map { $0.count }.max() ?? 0) {
            for l in lists where i < l.count { out.append(l[i]) }
        }
        return out
    }

    private static func capture<T>(_ f: @escaping () async throws -> T) async -> Result<T, Error> {
        do { return .success(try await f()) } catch { return .failure(error) }
    }
}
