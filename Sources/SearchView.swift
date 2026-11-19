import SwiftUI

struct SearchView: View {
    @EnvironmentObject var library: LibraryStore
    @State private var query = ""
    @State private var results: [Track] = []
    @State private var trending: [Track] = []
    @State private var loading = false
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            List {
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    if !library.state.searches.isEmpty {
                        Section("بحثك الأخير") {
                            ForEach(library.state.searches, id: \.self) { s in
                                Button { query = s } label: { Label(s, systemImage: "clock") }
                            }
                            Button("مسح السجل", role: .destructive) { library.clearSearches() }
                        }
                    }
                    Section("الأكثر رواجاً") {
                        ForEach(trending) { TrackRow(track: $0, list: trending) }
                    }
                } else {
                    if loading { HStack { Spacer(); ProgressView(); Spacer() } }
                    if let errorText { Text(errorText).foregroundStyle(.red) }
                    if !loading && results.isEmpty && errorText == nil {
                        Text("لا توجد نتائج").foregroundStyle(.secondary)
                    }
                    ForEach(results) { TrackRow(track: $0, list: results) }
                }
            }
            .listStyle(.plain)
            .navigationTitle("بحث")
            .searchable(text: $query, prompt: "ابحث عن أغنية أو فنان")
            .onSubmit(of: .search) { library.addSearch(query) }
            .task {
                guard trending.isEmpty else { return }
                if let t = try? await JamendoAPI.trending(), !t.isEmpty {
                    trending = t
                } else if let t = try? await AudiusAPI.trending() {
                    trending = t
                }
            }

            .task(id: query) {
                let q = query.trimmingCharacters(in: .whitespaces)
                guard !q.isEmpty else { results = []; errorText = nil; return }
                try? await Task.sleep(nanoseconds: 400_000_000)
                if Task.isCancelled { return }
                loading = true
                do {
                    let r = try await MusicSearch.search(q)
                    if !Task.isCancelled { results = r; errorText = nil }
                } catch {
                    if !Task.isCancelled {
                        errorText = "تعذر البحث: \(error.localizedDescription)"
                    }
                }
                loading = false
            }
        }
    }
}
