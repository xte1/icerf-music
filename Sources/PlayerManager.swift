import AVFoundation
import MediaPlayer
import UIKit

@MainActor
final class PlayerManager: ObservableObject {
    enum RepeatMode { case off, all, one }

    @Published private(set) var current: Track?
    @Published private(set) var queue: [Track] = []
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: Double = 0
    @Published private(set) var duration: Double = 0
    @Published var shuffle = false
    @Published var repeatMode: RepeatMode = .off

    let player = AVPlayer()
    private var index = 0
    private var timeObserver: Any?
    private var statusObs: NSKeyValueObservation?
    private var artwork: MPMediaItemArtwork?

    init() {
        // تشغيل في الخلفية وعند قفل الشاشة
        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(.playback, mode: .default, options: [])
        try? s.setActive(true)

        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.5, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            let t = time.seconds
            Task { @MainActor in self?.tick(t) }
        }

        statusObs = player.observe(\.timeControlStatus) { [weak self] _, _ in
            Task { @MainActor in
                guard let self else { return }
                self.isPlaying = self.player.timeControlStatus != .paused
                self.updateNowPlaying()
            }
        }

        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.trackEnded() }
        }

        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { [weak self] n in
            guard let v = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: v) else { return }
            let o = (n.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt) ?? 0
            let resume = AVAudioSession.InterruptionOptions(rawValue: o).contains(.shouldResume)
            Task { @MainActor in
                if type == .ended && resume { self?.player.play() }
            }
        }

        setupRemote()
    }

    // MARK: التحكم

    func play(_ track: Track, queue list: [Track]) {
        queue = list.isEmpty ? [track] : list
        index = queue.firstIndex(where: { $0.id == track.id }) ?? 0
        load(queue[index])
    }

    func toggle() {
        if player.timeControlStatus == .paused { player.play() } else { player.pause() }
    }

    func next() {
        guard !queue.isEmpty else { return }
        if shuffle && queue.count > 1 {
            var i = index
            while i == index { i = Int.random(in: 0..<queue.count) }
            index = i
        } else if index + 1 < queue.count {
            index += 1
        } else if repeatMode == .all {
            index = 0
        } else {
            player.pause()
            seek(to: 0)
            return
        }
        load(queue[index])
    }

    func previous() {
        if currentTime > 3 { seek(to: 0); return }
        guard !queue.isEmpty else { return }
        index = index > 0 ? index - 1 : queue.count - 1
        load(queue[index])
    }

    func seek(to seconds: Double) {
        player.seek(to: CMTime(seconds: seconds, preferredTimescale: 600))
        currentTime = seconds
        updateNowPlaying()
    }

    func cycleRepeat() {
        switch repeatMode {
        case .off: repeatMode = .all
        case .all: repeatMode = .one
        case .one: repeatMode = .off
        }
    }

    // MARK: داخلي

    private func load(_ t: Track) {
        current = t
        currentTime = 0
        duration = t.duration
        artwork = nil
        player.replaceCurrentItem(with: AVPlayerItem(url: t.playbackURL))
        player.play()
        updateNowPlaying()
        loadArtwork(t)
    }

    private func tick(_ t: Double) {
        currentTime = t.isFinite ? t : 0
        if let d = player.currentItem?.duration.seconds, d.isFinite, d > 0 { duration = d }
    }

    private func trackEnded() {
        if repeatMode == .one {
            seek(to: 0)
            player.play()
        } else {
            next()
        }
    }

    private func loadArtwork(_ t: Track) {
        guard let s = t.artworkURL, let u = URL(string: s) else { return }
        Task {
            guard let (data, _) = try? await URLSession.shared.data(from: u),
                  let img = UIImage(data: data) else { return }
            guard self.current?.id == t.id else { return }
            self.artwork = Self.makeArtwork(img)
            self.updateNowPlaying()
        }
    }

    nonisolated private static func makeArtwork(_ img: UIImage) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: img.size) { _ in img }
    }

    private func updateNowPlaying() {
        guard let t = current else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: t.title,
            MPMediaItemPropertyArtist: t.artist,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
        if let a = artwork { info[MPMediaItemPropertyArtwork] = a }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    // أزرار شاشة القفل ومركز التحكم
    private func setupRemote() {
        let c = MPRemoteCommandCenter.shared()
        c.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.player.play() }
            return .success
        }
        c.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.player.pause() }
            return .success
        }
        c.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.toggle() }
            return .success
        }
        c.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.next() }
            return .success
        }
        c.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.previous() }
            return .success
        }
        c.changePlaybackPositionCommand.addTarget { [weak self] e in
            guard let e = e as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            let pos = e.positionTime
            Task { @MainActor in self?.seek(to: pos) }
            return .success
        }
    }
}
