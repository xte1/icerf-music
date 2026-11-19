import Foundation

@MainActor
final class DownloadManager: ObservableObject {
    @Published var active: Set<String> = []
    @Published var errorText: String?

    func download(_ t: Track, store: LibraryStore) {
        guard !active.contains(t.id), !store.isDownloaded(t.id),
              let url = URL(string: t.streamURL), !t.streamURL.isEmpty else { return }
        active.insert(t.id)
        Task {
            do {
                let (tmp, _) = try await URLSession.shared.download(from: url)
                let ext: String
                if t.isVideo {
                    ext = url.pathExtension.isEmpty ? "mp4" : url.pathExtension
                } else {
                    ext = (url.pathExtension.isEmpty || url.pathExtension.count > 4) ? "mp3" : url.pathExtension
                }
                let safe = t.id.filter { $0.isLetter || $0.isNumber || $0 == "-" }
                let name = "\(safe).\(ext)"
                let dest = Paths.downloads.appendingPathComponent(name)
                try? FileManager.default.removeItem(at: dest)
                try FileManager.default.moveItem(at: tmp, to: dest)
                var local = t
                local.localFile = name
                store.addDownload(local)
            } catch {
                self.errorText = "فشل التحميل: \(error.localizedDescription)"
            }
            self.active.remove(t.id)
        }
    }
}
