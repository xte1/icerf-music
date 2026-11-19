import SwiftUI

struct LibraryView: View {
    @EnvironmentObject var library: LibraryStore
    @State private var tab = 0
    @State private var showNew = false
    @State private var newName = ""

    var body: some View {
        NavigationStack {
            VStack {
                Picker("", selection: $tab) {
                    Text("المفضلة").tag(0)
                    Text("قوائم التشغيل").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                if tab == 0 {
                    List {
                        if library.state.favorites.isEmpty {
                            Text("لا توجد أغاني مفضلة بعد").foregroundStyle(.secondary)
                        }
                        ForEach(library.state.favorites) {
                            TrackRow(track: $0, list: library.state.favorites)
                        }
                    }
                    .listStyle(.plain)
                } else {
                    List {
                        if library.state.playlists.isEmpty {
                            Text("أنشئ أول قائمة تشغيل بزر +").foregroundStyle(.secondary)
                        }
                        ForEach(library.state.playlists) { p in
                            NavigationLink {
                                PlaylistView(playlistID: p.id)
                            } label: {
                                Label("\(p.name) (\(p.tracks.count))", systemImage: "music.note.list")
                            }
                        }
                        .onDelete { idx in
                            for i in idx { library.deletePlaylist(library.state.playlists[i].id) }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("مكتبتي")
            .toolbar {
                if tab == 1 {
                    Button { showNew = true } label: { Image(systemName: "plus") }
                }
            }
            .alert("قائمة تشغيل جديدة", isPresented: $showNew) {
                TextField("الاسم", text: $newName)
                Button("إنشاء") { library.createPlaylist(newName); newName = "" }
                Button("إلغاء", role: .cancel) { newName = "" }
            }
        }
    }
}

struct PlaylistView: View {
    let playlistID: UUID
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: PlayerManager

    var playlist: Playlist? { library.state.playlists.first { $0.id == playlistID } }

    var body: some View {
        List {
            if let p = playlist {
                if p.tracks.isEmpty {
                    Text("القائمة فارغة، أضف أغاني من قائمة ⋯").foregroundStyle(.secondary)
                } else {
                    Button { player.play(p.tracks[0], queue: p.tracks) } label: {
                        Label("تشغيل الكل", systemImage: "play.fill")
                    }
                }
                ForEach(p.tracks) { TrackRow(track: $0, list: p.tracks) }
                    .onDelete { idx in
                        for i in idx { library.removeFromPlaylist(playlistID, p.tracks[i]) }
                    }
            }
        }
        .listStyle(.plain)
        .navigationTitle(playlist?.name ?? "")
    }
}
