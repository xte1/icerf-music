import SwiftUI

struct ContentView: View {
    @EnvironmentObject var player: PlayerManager
    @State private var showPlayer = false

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView {
                SearchView()
                    .tabItem { Label("بحث", systemImage: "magnifyingglass") }
                LibraryView()
                    .tabItem { Label("مكتبتي", systemImage: "heart.fill") }
                FilesView()
                    .tabItem { Label("ملفاتي", systemImage: "arrow.down.circle.fill") }
                AboutView()
                    .tabItem { Label("المطور", systemImage: "person.crop.circle") }
            }
            MiniPlayer { showPlayer = true }
                .padding(.bottom, 54)
        }
        .sheet(isPresented: $showPlayer) {
            PlayerView()
                .presentationDragIndicator(.hidden)
                .environment(\.layoutDirection, .rightToLeft)
        }
    }
}
