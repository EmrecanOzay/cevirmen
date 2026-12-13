import SwiftUI
import SwiftData

@main
struct CevirmenApp: App {
    @StateObject private var state = AppState()
    @StateObject private var speaker = Speaker()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
                .environmentObject(speaker)
                .tint(.indigo)
        }
        .modelContainer(for: TranslationRecord.self)
    }
}

struct RootView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        TabView(selection: $state.selectedTab) {
            TranslateView()
                .tabItem { Label("Çevir", systemImage: "character.bubble") }
                .tag(AppTab.translate)

            HistoryView()
                .tabItem { Label("Kayıtlar", systemImage: "clock.arrow.circlepath") }
                .tag(AppTab.history)

            SettingsView()
                .tabItem { Label("Ayarlar", systemImage: "gearshape") }
                .tag(AppTab.settings)
        }
    }
}
