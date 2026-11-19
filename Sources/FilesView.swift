import SwiftUI
import UniformTypeIdentifiers

struct FilesView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var dl: DownloadManager
    @State private var showURL = false
    @State private var urlText = ""
    @State private var showImporter = false

    var body: some View {
        NavigationStack {
            List {
                if library.state.downloads.isEmpty {
                    Text("لا توجد ملفات. حمّل أغاني من البحث أو أضف ملفاتك بزر +")
                        .foregroundStyle(.secondary)
                }
                if let e = dl.errorText { Text(e).foregroundStyle(.red) }
                ForEach(library.state.downloads) {
                    TrackRow(track: $0, list: library.state.downloads)
                }
                .onDelete { idx in
                    for i in idx { library.removeDownload(library.state.downloads[i]) }
                }
            }
            .listStyle(.plain)
            .navigationTitle("ملفاتي")
            .toolbar {
                Menu {
                    Button { showURL = true } label: { Label("من رابط مباشر", systemImage: "link") }
                    Button { showImporter = true } label: { Label("من الملفات", systemImage: "folder") }
                } label: { Image(systemName: "plus") }
            }
            .alert("تحميل من رابط", isPresented: $showURL) {
                TextField("https://example.com/song.mp3", text: $urlText)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.URL)
                Button("تحميل") { addURL() }
                Button("إلغاء", role: .cancel) { urlText = "" }
            } message: {
                Text("رابط مباشر لملف صوت (mp3, m4a) أو فيديو (mp4)")
            }
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.audio, .movie],
                          allowsMultipleSelection: true) { result in
                importFiles(result)
            }
        }
    }

    private func addURL() {
        let s = urlText.trimmingCharacters(in: .whitespaces)
        urlText = ""
        guard let u = URL(string: s), u.scheme?.hasPrefix("http") == true else { return }
        let ext = u.pathExtension.lowercased()
        let name = u.deletingPathExtension().lastPathComponent
        let t = Track(id: UUID().uuidString,
                      title: name.isEmpty ? "ملف" : name,
                      artist: "رابط مباشر",
                      streamURL: s,
                      isVideo: videoExtensions.contains(ext))
        dl.download(t, store: library)
    }

    private func importFiles(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result else { return }
        for u in urls {
            let access = u.startAccessingSecurityScopedResource()
            defer { if access { u.stopAccessingSecurityScopedResource() } }
            let id = UUID().uuidString
            let ext = u.pathExtension.lowercased()
            let fileName = "\(id).\(ext)"
            let dest = Paths.downloads.appendingPathComponent(fileName)
            do {
                try FileManager.default.copyItem(at: u, to: dest)
                library.addDownload(Track(id: id,
                                          title: u.deletingPathExtension().lastPathComponent,
                                          artist: "ملف محلي",
                                          localFile: fileName,
                                          isVideo: videoExtensions.contains(ext)))
            } catch {
                dl.errorText = "تعذر استيراد الملف"
            }
        }
    }
}
