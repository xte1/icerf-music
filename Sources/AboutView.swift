import SwiftUI

struct AboutView: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "music.note.house.fill")
                            .font(.system(size: 56)).foregroundStyle(.green)
                        Text("ICERF Music").font(.title2.bold())
                        Text("الإصدار 1.0").font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                Section("معلومات المطور") {
                    link("Instagram", "eng_azawy", "camera.fill", "https://instagram.com/eng_azawy")
                    link("Telegram", "bavarite", "paperplane.fill", "https://t.me/bavarite")
                    link("TikTok", "eyesiq", "play.rectangle.fill", "https://www.tiktok.com/@eyesiq")
                    link("الموقع", "icerf.netlify.app", "globe", "https://icerf.netlify.app")
                }
                Section("عن التطبيق") {
                    Text("تشغيل مستمر في الخلفية وعند قفل الشاشة، تحكم من شاشة القفل، تحميل للاستماع بدون إنترنت، وبحث في مكتبة Audius المجانية.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("المطور")
        }
    }

    private func link(_ title: String, _ sub: String, _ icon: String, _ url: String) -> some View {
        Link(destination: URL(string: url)!) {
            HStack {
                Image(systemName: icon).frame(width: 28).foregroundStyle(.green)
                VStack(alignment: .leading) {
                    Text(title)
                    Text(sub).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "arrow.up.left.square").foregroundStyle(.secondary)
            }
        }
    }
}
