import SwiftUI

struct Artwork: View {
    let url: String?
    let size: CGFloat
    var body: some View {
        Group {
            if let url, let u = URL(string: url) {
                AsyncImage(url: u) { phase in
                    if let img = phase.image { img.resizable().scaledToFill() } else { placeholder }
                }
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size > 100 ? 18 : 8))
    }
    private var placeholder: some View {
        ZStack {
            Color.gray.opacity(0.25)
            Image(systemName: "music.note").foregroundStyle(.secondary)
        }
    }
}

struct TrackRow: View {
    let track: Track
    let list: [Track]
    @EnvironmentObject var player: PlayerManager
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var dl: DownloadManager

    var body: some View {
        HStack(spacing: 12) {
            Artwork(url: track.artworkURL, size: 50)
                .overlay {
                    if track.isVideo { Image(systemName: "play.rectangle.fill").foregroundStyle(.white.opacity(0.9)) }
                }
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                Text(track.artist).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            if dl.active.contains(track.id) {
                ProgressView()
            } else if library.isDownloaded(track.id) {
                Image(systemName: "arrow.down.circle.fill").foregroundStyle(.green)
            }
            Menu {
                Button {
                    library.toggleFavorite(track)
                } label: {
                    Label(library.isFavorite(track.id) ? "إزالة من المفضلة" : "إضافة للمفضلة",
                          systemImage: library.isFavorite(track.id) ? "heart.slash" : "heart")
                }
                if !library.isDownloaded(track.id) && !track.streamURL.isEmpty {
                    Button { dl.download(track, store: library) } label: {
                        Label("تحميل", systemImage: "arrow.down.circle")
                    }
                }
                if !library.state.playlists.isEmpty {
                    Menu {
                        ForEach(library.state.playlists) { p in
                            Button(p.name) { library.addToPlaylist(p.id, track) }
                        }
                    } label: {
                        Label("إضافة لقائمة تشغيل", systemImage: "text.badge.plus")
                    }
                }
            } label: {
                Image(systemName: "ellipsis").padding(10).contentShape(Rectangle())
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { player.play(track, queue: list) }
    }
}

struct MiniPlayer: View {
    @EnvironmentObject var player: PlayerManager
    let onTap: () -> Void

    var body: some View {
        if let t = player.current {
            HStack(spacing: 12) {
                Artwork(url: t.artworkURL, size: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text(t.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                    Text(t.artist).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
                Button { player.toggle() } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill").font(.title3)
                }
                Button { player.next() } label: {
                    Image(systemName: "forward.fill").font(.title3)
                }
            }
            .padding(10)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
            .padding(.horizontal, 8)
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
        }
    }
}
