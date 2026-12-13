import SwiftUI

/// Kaynak dil ⇄ hedef dil seçici.
struct LanguageBar: View {
    @EnvironmentObject private var state: AppState
    @State private var swapTick = false

    var body: some View {
        HStack(spacing: 8) {
            languageMenu(selected: state.source) { state.setSource($0) }

            Button {
                withAnimation(.snappy) { state.swapLanguages() }
                swapTick.toggle()
            } label: {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.headline)
                    .foregroundStyle(.indigo)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color(.secondarySystemGroupedBackground)))
                    .rotationEffect(.degrees(swapTick ? 180 : 0))
                    .animation(.snappy, value: swapTick)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dilleri değiştir")
            .sensoryFeedback(.selection, trigger: swapTick)

            languageMenu(selected: state.target) { state.setTarget($0) }
        }
        .padding(.top, 4)
    }

    private func languageMenu(selected: AppLanguage, onSelect: @escaping (AppLanguage) -> Void) -> some View {
        Menu {
            ForEach(AppLanguage.allCases) { language in
                Button {
                    onSelect(language)
                } label: {
                    if language == selected {
                        Label("\(language.flag) \(language.name)", systemImage: "checkmark")
                    } else {
                        Text("\(language.flag) \(language.name)")
                    }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text(selected.flag)
                Text(selected.name)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(Capsule().fill(Color(.secondarySystemGroupedBackground)))
        }
    }
}
