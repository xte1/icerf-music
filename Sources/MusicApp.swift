import SwiftUI

@main
struct MusicApp: App {
    @StateObject private var player = PlayerManager()
    @StateObject private var library = LibraryStore()
    @StateObject private var downloads = DownloadManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(player)
                .environmentObject(library)
                .environmentObject(downloads)
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(.dark)
                .tint(.green)
        }
    }
}
