import SwiftData
import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var speaker: Speaker
    @Environment(\.modelContext) private var context
    @Query(sort: \TranslationRecord.date, order: .reverse) private var records: [TranslationRecord]

    @State private var filter: Filter = .history
    @State private var searchText = ""
    @State private var confirmClear = false

    enum Filter: String, CaseIterable, Identifiable {
        case history = "Geçmiş"
        case favorites = "Favoriler"
        var id: String { rawValue }
    }

    private var filtered: [TranslationRecord] {
        let query = searchText.trimmed
        return records.filter { record in
            let passesFilter = filter == .history || record.isFavorite
            let passesSearch = query.isEmpty
                || record.sourceText.localizedCaseInsensitiveContains(query)
                || record.translatedText.localizedCaseInsensitiveContains(query)
            return passesFilter && passesSearch
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Görünüm", selection: $filter) {
                        ForEach(Filter.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }

                if filtered.isEmpty {
                    emptyState
                        .listRowBackground(Color.clear)
                } else {
                    Section {
                        ForEach(filtered) { record in
                            HistoryRow(record: record)
                                .contentShape(Rectangle())
                                .onTapGesture { state.open(record) }
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        delete(record)
                                    } label: {
                                        Label("Sil", systemImage: "trash")
                                    }
                                }
                                .swipeActions(edge: .leading) {
                                    Button {
                                        record.isFavorite.toggle()
                                        try? context.save()
                                    } label: {
                                        Label(record.isFavorite ? "Çıkar" : "Favori",
                                              systemImage: record.isFavorite ? "star.slash" : "star")
                                    }
                                    .tint(.yellow)
                                }
                                .contextMenu {
                                    Button {
                                        UIPasteboard.general.string = record.translatedText
                                    } label: {
                                        Label("Çeviriyi kopyala", systemImage: "doc.on.doc")
                                    }
                                    if let target = record.target {
                                        Button {
                                            speaker.speak(record.translatedText, language: target)
                                        } label: {
                                            Label("Sesli oku", systemImage: "speaker.wave.2")
                                        }
                                    }
                                    Button {
                                        state.open(record)
                                    } label: {
                                        Label("Çeviri ekranında aç", systemImage: "arrow.up.forward.app")
                                    }
                                    Button(role: .destructive) {
                                        delete(record)
                                    } label: {
                                        Label("Sil", systemImage: "trash")
                                    }
                                }
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Kayıtlarda ara")
            .navigationTitle("Kayıtlar")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Temizle") { confirmClear = true }
                        .disabled(filter == .favorites || records.allSatisfy { $0.isFavorite })
                }
            }
            .confirmationDialog("Favoriler dışındaki tüm geçmiş silinsin mi?",
                                isPresented: $confirmClear,
                                titleVisibility: .visible) {
                Button("Geçmişi Temizle", role: .destructive) {
                    for record in records where !record.isFavorite {
                        delete(record)
                    }
                }
                Button("Vazgeç", role: .cancel) {}
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if !searchText.trimmed.isEmpty {
            ContentUnavailableView.search(text: searchText)
        } else if filter == .favorites {
            ContentUnavailableView("Henüz favori yok",
                                   systemImage: "star",
                                   description: Text("Bir çevirinin yanındaki yıldıza dokun ya da geçmişte sağa kaydır."))
        } else {
            ContentUnavailableView("Geçmiş boş",
                                   systemImage: "clock",
                                   description: Text("Yaptığın çeviriler burada listelenir."))
        }
    }

    private func delete(_ record: TranslationRecord) {
        if state.currentRecord === record {
            state.currentRecord = nil
        }
        context.delete(record)
        try? context.save()
    }
}

struct HistoryRow: View {
    let record: TranslationRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text("\(record.source?.flag ?? "") → \(record.target?.flag ?? "")")
                    .font(.caption)
                if record.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.caption2)
                        .foregroundStyle(.yellow)
                }
                Spacer()
                Text(record.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(record.sourceText)
                .font(.body)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            Text(record.translatedText)
                .font(.body.weight(.semibold))
                .lineLimit(3)
        }
        .padding(.vertical, 4)
    }
}
