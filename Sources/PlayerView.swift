import SwiftUI
import AVKit

struct PlayerView: View {
    @EnvironmentObject var player: PlayerManager
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var dl: DownloadManager
    @State private var seeking = false
    @State private var seekValue = 0.0

    var body: some View {
        VStack(spacing: 22) {
            Capsule().fill(.secondary).frame(width: 40, height: 5).padding(.top, 8)
            if let t = player.current {
                if t.isVideo {
                    VideoPlayer(player: player.player)
                        .frame(height: 240)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                } else {
                    Artwork(url: t.artworkURL, size: 300)
                }

                VStack(spacing: 4) {
                    Text(t.title).font(.title3.bold()).multilineTextAlignment(.center)
                    Text(t.artist).foregroundStyle(.secondary)
                }

                VStack(spacing: 4) {
                    Slider(
                        value: Binding(
                            get: { seeking ? seekValue : player.currentTime },
                            set: { seekValue = $0 }),
                        in: 0...max(player.duration, 1),
                        onEditingChanged: { editing in
                            seeking = editing
                            if !editing { player.seek(to: seekValue) }
                        })
                    HStack {
                        Text(fmt(seeking ? seekValue : player.currentTime))
                        Spacer()
                        Text(fmt(player.duration))
                    }
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                }

                HStack(spacing: 28) {
                    Button { player.shuffle.toggle() } label: {
                        Image(systemName: "shuffle").foregroundStyle(player.shuffle ? Color.green : .secondary)
                    }
                    Button { player.previous() } label: { Image(systemName: "backward.fill").font(.title2) }
                    Button { player.toggle() } label: {
                        Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 66))
                    }
                    Button { player.next() } label: { Image(systemName: "forward.fill").font(.title2) }
                    Button { player.cycleRepeat() } label: {
                        Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                            .foregroundStyle(player.repeatMode == .off ? .secondary : Color.green)
                    }
                }
                .font(.title3)

                HStack(spacing: 44) {
                    Button { library.toggleFavorite(t) } label: {
                        Image(systemName: library.isFavorite(t.id) ? "heart.fill" : "heart").font(.title3)
                    }
                    if dl.active.contains(t.id) {
                        ProgressView()
                    } else if library.isDownloaded(t.id) {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).font(.title3)
                    } else if !t.streamURL.isEmpty {
                        Button { dl.download(t, store: library) } label: {
                            Image(systemName: "arrow.down.circle").font(.title3)
                        }
                    }
                }
            }
            Spacer()
        }
        .padding(.horizontal, 24)
        .buttonStyle(.plain)
    }
}
