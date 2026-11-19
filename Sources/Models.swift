import Foundation

enum Paths {
    static var documents: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    static var downloads: URL {
        let u = documents.appendingPathComponent("Downloads", isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
}

let videoExtensions = ["mp4", "mov", "m4v"]

struct Track: Identifiable, Codable, Hashable {
    var id: String
    var title: String
    var artist: String
    var artworkURL: String? = nil
    var duration: Double = 0
    var streamURL: String = ""
    var localFile: String? = nil
    var isVideo: Bool = false

    var playbackURL: URL {
        if let f = localFile {
            let u = Paths.downloads.appendingPathComponent(f)
            if FileManager.default.fileExists(atPath: u.path) { return u }
        }
        return URL(string: streamURL) ?? URL(string: "about:blank")!
    }
}

struct Playlist: Identifiable, Codable {
    var id = UUID()
    var name: String
    var tracks: [Track] = []
}

func fmt(_ s: Double) -> String {
    guard s.isFinite, s >= 0 else { return "0:00" }
    let i = Int(s)
    return String(format: "%d:%02d", i / 60, i % 60)
}
