import PhotosUI
import SwiftData
import SwiftUI
import Translation

struct TranslateView: View {
    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var speaker: Speaker
    @StateObject private var speech = SpeechRecognizer()
    @Environment(\.modelContext) private var context
    @AppStorage("autoSaveHistory") private var autoSave = true

    @State private var configuration: TranslationSession.Configuration?
    @State private var isTranslating = false
    @State private var errorText: String?
    @State private var debounceTask: Task<Void, Never>?

    @State private var showImageSource = false
    @State private var showCamera = false
    @State private var showPhotoPicker = false
    @State private var photoItem: PhotosPickerItem?
    @State private var isScanning = false
    @State private var copied = false
    @State private var showBigText = false
    @State private var favoriteTick = false

    @FocusState private var inputFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    LanguageBar()
                    inputCard
                    outputCard
                    if let message = errorText ?? speech.errorMessage {
                        errorBanner(message)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Çevirmen")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Bitti") { inputFocused = false }
                }
            }
        }
        .translationTask(configuration) { session in
            await runTranslation(with: session)
        }
        .onChange(of: state.inputText) { _, _ in
            scheduleTranslation()
        }
        .onChange(of: state.source) { _, _ in
            scheduleTranslation(immediate: true)
        }
        .onChange(of: state.target) { _, _ in
            scheduleTranslation(immediate: true)
        }
        .onChange(of: speech.transcript) { _, newValue in
            state.inputText = newValue
        }
        .confirmationDialog("Metni nereden alalım?", isPresented: $showImageSource, titleVisibility: .visible) {
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                Button("Fotoğraf Çek") { showCamera = true }
            }
            Button("Fotoğraf Arşivinden Seç") { showPhotoPicker = true }
            Button("Vazgeç", role: .cancel) {}
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { image in
                Task { await scan(image) }
            }
            .ignoresSafeArea()
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    await scan(image)
                }
                photoItem = nil
            }
        }
        .fullScreenCover(isPresented: $showBigText) {
            BigTextView(text: state.outputText, language: state.target)
                .environmentObject(speaker)
        }
        .sensoryFeedback(.success, trigger: copied)
        .sensoryFeedback(.impact(weight: .light), trigger: favoriteTick)
    }

    // MARK: - Giriş kartı

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(state.source.flag) \(state.source.name)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if !state.inputText.isEmpty {
                    Button {
                        speech.stop()
                        speaker.stop()
                        state.clear()
                        errorText = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Temizle")
                }
            }

            ZStack(alignment: .topLeading) {
                if state.inputText.isEmpty {
                    Text(isScanning ? "Fotoğraftaki yazı okunuyor…" : "Yaz, konuş ya da fotoğraf çek")
                        .font(.title3)
                        .foregroundStyle(.tertiary)
                        .padding(.top, 8)
                        .padding(.leading, 5)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $state.inputText)
                    .font(.title3)
                    .focused($inputFocused)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 120, maxHeight: 260)
            }

            HStack(spacing: 10) {
                micButton
                roundButton("camera", label: "Fotoğraftan çevir") {
                    inputFocused = false
                    showImageSource = true
                }
                PasteButton(payloadType: String.self) { strings in
                    let pasted = strings.first ?? ""
                    Task { @MainActor in
                        state.currentRecord = nil
                        state.inputText = pasted
                    }
                }
                .labelStyle(.iconOnly)
                .buttonBorderShape(.circle)
                .tint(Color(.tertiarySystemFill))

                Spacer()

                if isScanning {
                    ProgressView()
                }
                if !state.inputText.isEmpty {
                    roundButton(speaker.isSpeaking ? "stop.fill" : "speaker.wave.2", label: "Sesli oku") {
                        if speaker.isSpeaking { speaker.stop() } else { speaker.speak(state.inputText, language: state.source) }
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    private var micButton: some View {
        Button {
            inputFocused = false
            speaker.stop()
            if !speech.isRecording {
                state.currentRecord = nil
            }
            speech.toggle(language: state.source)
        } label: {
            Image(systemName: speech.isRecording ? "waveform" : "mic.fill")
                .font(.system(size: 18, weight: .semibold))
                .symbolEffect(.variableColor.iterative, isActive: speech.isRecording)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(speech.isRecording ? Color.red : Color.indigo))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(speech.isRecording ? "Kaydı durdur" : "Konuş")
    }

    // MARK: - Çeviri kartı

    private var outputCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(state.target.flag) \(state.target.name)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if isTranslating {
                    ProgressView().controlSize(.small)
                }
            }

            Text(state.outputText.isEmpty ? "Çeviri burada görünecek" : state.outputText)
                .font(.title3.weight(.medium))
                .foregroundStyle(state.outputText.isEmpty ? HierarchicalShapeStyle.tertiary : HierarchicalShapeStyle.primary)
                .frame(maxWidth: .infinity, minHeight: 90, alignment: .topLeading)
                .textSelection(.enabled)
                .animation(.easeOut(duration: 0.15), value: state.outputText)

            if !state.outputText.isEmpty {
                HStack(spacing: 10) {
                    roundButton(speaker.isSpeaking ? "stop.fill" : "speaker.wave.2.fill", label: "Çeviriyi sesli oku") {
                        if speaker.isSpeaking { speaker.stop() } else { speaker.speak(state.outputText, language: state.target) }
                    }
                    roundButton(copied ? "checkmark" : "doc.on.doc", label: "Kopyala") {
                        UIPasteboard.general.string = state.outputText
                        copied = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
                    }
                    roundButton(isCurrentFavorite ? "star.fill" : "star", tint: isCurrentFavorite ? .yellow : .primary, label: "Favori") {
                        toggleFavorite()
                    }
                    ShareLink(item: state.outputText) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color(.tertiarySystemFill)))
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    roundButton("arrow.up.left.and.arrow.down.right", label: "Büyük göster") {
                        showBigText = true
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.indigo.opacity(0.10))
        )
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text(message)
                .font(.footnote)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                errorText = nil
                speech.errorMessage = nil
            } label: {
                Image(systemName: "xmark").font(.footnote.weight(.bold))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.orange.opacity(0.12))
        )
    }

    private func roundButton(_ symbol: String,
                             tint: Color = .primary,
                             label: String,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(tint)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 44, height: 44)
                .background(Circle().fill(Color(.tertiarySystemFill)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    // MARK: - Çeviri akışı

    private var isCurrentFavorite: Bool {
        _ = favoriteTick
        guard let record = state.currentRecord, !record.isDeleted else { return false }
        return record.isFavorite
    }

    private func scheduleTranslation(immediate: Bool = false) {
        debounceTask?.cancel()
        let text = state.inputText.trimmed
        if text.isEmpty {
            state.outputText = ""
            state.lastTranslatedKey = ""
            state.currentRecord = nil
            return
        }
        let key = state.key(text: text, source: state.source, target: state.target)
        if key == state.lastTranslatedKey { return }

        debounceTask = Task { @MainActor in
            if !immediate {
                try? await Task.sleep(for: .milliseconds(400))
            }
            if Task.isCancelled { return }
            triggerTranslation()
        }
    }

    private func triggerTranslation() {
        let source = state.source.localeLanguage
        let target = state.target.localeLanguage
        if var current = configuration, current.source == source, current.target == target {
            current.invalidate()
            configuration = current
        } else {
            configuration = TranslationSession.Configuration(source: source, target: target)
        }
    }

    @MainActor
    private func runTranslation(with session: TranslationSession) async {
        let text = state.inputText.trimmed
        guard !text.isEmpty else { return }
        let source = state.source
        let target = state.target

        isTranslating = true
        defer { isTranslating = false }

        do {
            let result = try await LineTranslator.translate(text, with: session)
            // Bu arada metin ya da dil değiştiyse eski sonucu gösterme.
            guard text == state.inputText.trimmed, source == state.source, target == state.target else { return }
            state.outputText = result
            state.lastTranslatedKey = state.key(text: text, source: source, target: target)
            errorText = nil
            if autoSave {
                saveToHistory(text: text, result: result, source: source, target: target)
            }
        } catch is CancellationError {
            // Yeni bir çeviri başladı.
        } catch {
            if (error as? CocoaError)?.code == .userCancelled { return }
            errorText = "Çeviri yapılamadı. Bu dil çifti için çevrimdışı paket henüz inmemiş olabilir: internete bağlıyken Ayarlar sekmesinden indir. (\(error.localizedDescription))"
        }
    }

    private func saveToHistory(text: String, result: String, source: AppLanguage, target: AppLanguage) {
        if let record = state.currentRecord,
           record.modelContext != nil,
           !record.isDeleted,
           record.sourceLang == source.rawValue,
           record.targetLang == target.rawValue,
           isContinuation(of: record.sourceText, newText: text) {
            record.sourceText = text
            record.translatedText = result
            record.date = .now
        } else {
            let record = TranslationRecord(sourceText: text,
                                           translatedText: result,
                                           sourceLang: source.rawValue,
                                           targetLang: target.rawValue)
            context.insert(record)
            state.currentRecord = record
        }
    }

    /// Kullanıcı aynı metni yazmaya/düzeltmeye devam ediyorsa yeni kayıt açma.
    private func isContinuation(of oldText: String, newText: String) -> Bool {
        let common = zip(oldText, newText).prefix { $0 == $1 }.count
        let shorter = min(oldText.count, newText.count)
        return common >= min(8, max(shorter, 1))
    }

    private func toggleFavorite() {
        let text = state.inputText.trimmed
        guard !text.isEmpty, !state.outputText.isEmpty else { return }
        if let record = state.currentRecord, record.modelContext != nil, !record.isDeleted {
            record.isFavorite.toggle()
        } else {
            let record = TranslationRecord(sourceText: text,
                                           translatedText: state.outputText,
                                           sourceLang: state.source.rawValue,
                                           targetLang: state.target.rawValue,
                                           isFavorite: true)
            context.insert(record)
            state.currentRecord = record
        }
        try? context.save()
        favoriteTick.toggle()
    }

    // MARK: - Fotoğraftan metin

    @MainActor
    private func scan(_ image: UIImage) async {
        isScanning = true
        errorText = nil
        defer { isScanning = false }
        do {
            let text = try await TextRecognizer.recognize(in: image, language: state.source)
            if text.trimmed.isEmpty {
                errorText = "Fotoğrafta okunabilir yazı bulunamadı. Daha yakından ve net çekmeyi dene."
            } else {
                state.currentRecord = nil
                state.inputText = text
            }
        } catch {
            errorText = "Yazı okunamadı: \(error.localizedDescription)"
        }
    }
}

// MARK: - Büyük yazı ekranı (karşıdakine göstermek için)

struct BigTextView: View {
    let text: String
    let language: AppLanguage
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var speaker: Speaker

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color(.systemBackground).ignoresSafeArea()
            ScrollView {
                Text(text)
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.4)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 24)
                    .padding(.top, 90)
            }
            HStack(spacing: 12) {
                Button {
                    speaker.speak(text, language: language)
                } label: {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.title2.weight(.semibold))
                        .frame(width: 52, height: 52)
                        .background(Circle().fill(Color(.tertiarySystemFill)))
                }
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.title2.weight(.semibold))
                        .frame(width: 52, height: 52)
                        .background(Circle().fill(Color(.tertiarySystemFill)))
                }
            }
            .buttonStyle(.plain)
            .padding()
        }
    }
}
