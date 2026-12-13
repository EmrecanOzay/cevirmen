import SwiftUI
import Translation

struct SettingsView: View {
    @EnvironmentObject private var speaker: Speaker
    @AppStorage("speechRate") private var speechRate: Double = 0.5
    @AppStorage("autoSaveHistory") private var autoSave = true
    @State private var refreshID = UUID()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LanguagePackRow(first: .turkish, second: .english)
                    LanguagePackRow(first: .turkish, second: .russian)
                    LanguagePackRow(first: .english, second: .russian)
                } header: {
                    Text("Çevrimdışı çeviri paketleri")
                } footer: {
                    Text("İnternet varken bir kez indir; sonra çeviri tamamen internetsiz çalışır. Paketleri iPhone Ayarlar › Uygulamalar › Çeviri › İndirilen Diller bölümünden de yönetebilirsin.")
                }

                Section {
                    ForEach(AppLanguage.allCases) { language in
                        HStack {
                            Text("\(language.flag) \(language.name)")
                            Spacer()
                            if SpeechRecognizer.isOfflineAvailable(for: language) {
                                Label("Çevrimdışı", systemImage: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                                    .font(.footnote)
                            } else {
                                Label("İnternet gerekli", systemImage: "wifi")
                                    .foregroundStyle(.orange)
                                    .font(.footnote)
                            }
                        }
                    }
                } header: {
                    Text("Sesle konuşma (ses tanıma)")
                } footer: {
                    Text("Çevrimdışı olmayan dil için: iPhone Ayarlar › Genel › Klavye › Klavyeler › Yeni Klavye Ekle ile o dilin klavyesini ekle ve Dikte'yi aç. iPhone dikte modelini indirir; ardından bu ekranı yeniden aç.")
                }
                .id(refreshID)

                Section {
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Okuma hızı")
                            Spacer()
                            Text(rateLabel).foregroundStyle(.secondary)
                        }
                        Slider(value: $speechRate, in: 0.3...0.65)
                    }
                    ForEach(AppLanguage.allCases) { language in
                        Button {
                            speaker.speak(sample(for: language), language: language)
                        } label: {
                            HStack {
                                Text("\(language.flag) \(Speaker.qualityDescription(for: language))")
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "play.circle.fill")
                            }
                        }
                    }
                } header: {
                    Text("Sesli okuma")
                } footer: {
                    Text("Daha doğal ses için: iPhone Ayarlar › Erişilebilirlik › Seslendirilen İçerik › Sesler bölümünden Türkçe, Rusça ve İngilizce için “Gelişmiş” ya da “Premium” sesi indir. Uygulama en iyi sesi kendiliğinden seçer.")
                }
                .id(refreshID)

                Section("Kayıtlar") {
                    Toggle("Çevirileri geçmişe otomatik kaydet", isOn: $autoSave)
                }

                Section {
                    Text("Çeviri, ses tanıma, sesli okuma ve fotoğraftan yazı okuma Apple'ın cihaz içi motorlarıyla telefonunda yapılır. Metinlerin hiçbir sunucuya gönderilmez.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Gizlilik")
                }
            }
            .navigationTitle("Ayarlar")
            .onAppear { refreshID = UUID() }
        }
    }

    private var rateLabel: String {
        switch speechRate {
        case ..<0.42: return "Yavaş"
        case ..<0.55: return "Normal"
        default: return "Hızlı"
        }
    }

    private func sample(for language: AppLanguage) -> String {
        switch language {
        case .turkish: return "Merhaba, nasılsınız?"
        case .english: return "Hello, how are you?"
        case .russian: return "Здравствуйте, как дела?"
        }
    }
}

/// Bir dil çiftinin çevrimdışı paket durumunu gösterir ve indirir.
struct LanguagePackRow: View {
    let first: AppLanguage
    let second: AppLanguage

    private enum PackState {
        case checking, installed, downloadable, unsupported
    }

    @State private var packState: PackState = .checking
    @State private var configuration: TranslationSession.Configuration?
    @State private var isDownloading = false

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(first.flag) \(first.name)  ⇄  \(second.flag) \(second.name)")
                    .font(.subheadline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            trailing
        }
        .task { await refresh() }
        .translationTask(configuration) { session in
            do {
                try await session.prepareTranslation()
            } catch {
                // Kullanıcı vazgeçti ya da internet yok; durum yeniden kontrol edilir.
            }
            await refresh()
            await MainActor.run { isDownloading = false }
        }
    }

    @ViewBuilder
    private var trailing: some View {
        if isDownloading || packState == .checking {
            ProgressView()
        } else {
            switch packState {
            case .installed:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .font(.title3)
            case .downloadable:
                Button("İndir") { download() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
            case .unsupported:
                Image(systemName: "xmark.circle")
                    .foregroundStyle(.secondary)
            case .checking:
                EmptyView()
            }
        }
    }

    private var subtitle: String {
        switch packState {
        case .checking: return "Kontrol ediliyor…"
        case .installed: return "İndirildi · internetsiz çalışır"
        case .downloadable: return isDownloading ? "İndiriliyor…" : "İndirilmesi gerekiyor"
        case .unsupported: return "Bu cihazda desteklenmiyor"
        }
    }

    private func download() {
        isDownloading = true
        let source = first.localeLanguage
        let target = second.localeLanguage
        if var current = configuration {
            current.invalidate()
            configuration = current
        } else {
            configuration = TranslationSession.Configuration(source: source, target: target)
        }
    }

    @MainActor
    private func refresh() async {
        let availability = LanguageAvailability()
        let forward = await availability.status(from: first.localeLanguage, to: second.localeLanguage)
        let backward = await availability.status(from: second.localeLanguage, to: first.localeLanguage)
        if forward == .unsupported || backward == .unsupported {
            packState = .unsupported
        } else if forward == .installed && backward == .installed {
            packState = .installed
        } else {
            packState = .downloadable
        }
    }
}
