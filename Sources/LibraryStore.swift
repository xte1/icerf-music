import Foundation

final class LibraryStore: ObservableObject {
    struct State: Codable {
        var favorites: [Track] = []
        var downloads: [Track] = []
        var playlists: [Playlist] = []
        var searches: [String] = []
    }

    @Published var state = State() { didSet { save() } }
    private let url = Paths.documents.appendingPathComponent("library.json")

    init() {
        if let d = try? Data(contentsOf: url),
           let s = try? JSONDecoder().decode(State.self, from: d) {
            state = s
        }
    }

    private func save() {
        if let d = try? JSONEncoder().encode(state) { try? d.write(to: url) }
    }

    // المفضلة
    func isFavorite(_ id: String) -> Bool { state.favorites.contains { $0.id == id } }
    func toggleFavorite(_ t: Track) {
        if let i = state.favorites.firstIndex(where: { $0.id == t.id }) {
            state.favorites.remove(at: i)
        } else {
            state.favorites.insert(t, at: 0)
        }
    }

    // التنزيلات
    func isDownloaded(_ id: String) -> Bool { state.downloads.contains { $0.id == id } }
    func addDownload(_ t: Track) {
        state.downloads.removeAll { $0.id == t.id }
        state.downloads.insert(t, at: 0)
    }
    func removeDownload(_ t: Track) {
        if let f = t.localFile {
            try? FileManager.default.removeItem(at: Paths.downloads.appendingPathComponent(f))
        }
        state.downloads.removeAll { $0.id == t.id }
    }

    // سجل البحث
    func addSearch(_ q: String) {
        let s = q.trimmingCharacters(in: .whitespaces)
        guard !s.isEmpty else { return }
        state.searches.removeAll { $0 == s }
        state.searches.insert(s, at: 0)
        state.searches = Array(state.searches.prefix(10))
    }
    func clearSearches() { state.searches = [] }

    // قوائم التشغيل
    func createPlaylist(_ name: String) {
        let n = name.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty else { return }
        state.playlists.append(Playlist(name: n))
    }
    func deletePlaylist(_ id: UUID) { state.playlists.removeAll { $0.id == id } }
    func addToPlaylist(_ id: UUID, _ t: Track) {
        guard let i = state.playlists.firstIndex(where: { $0.id == id }) else { return }
        if !state.playlists[i].tracks.contains(where: { $0.id == t.id }) {
            state.playlists[i].tracks.append(t)
        }
    }
    func removeFromPlaylist(_ id: UUID, _ t: Track) {
        guard let i = state.playlists.firstIndex(where: { $0.id == id }) else { return }
        state.playlists[i].tracks.removeAll { $0.id == t.id }
    }
}
