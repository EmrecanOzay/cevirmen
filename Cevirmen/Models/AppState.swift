import SwiftUI

enum AppTab: Hashable {
    case translate, history, settings
}

/// Sekmeler arasında paylaşılan durum: seçili diller, giriş ve çeviri metni.
final class AppState: ObservableObject {
    @Published var selectedTab: AppTab = .translate
    @Published var source: AppLanguage
    @Published var target: AppLanguage
    @Published var inputText: String = ""
    @Published var outputText: String = ""

    /// O an düzenlenen kayıt (yazmaya devam edildikçe aynı kayıt güncellenir).
    var currentRecord: TranslationRecord?
    /// Son başarılı çevirinin anahtarı; aynı metin tekrar çevrilmez.
    var lastTranslatedKey: String = ""

    init() {
        let defaults = UserDefaults.standard
        let savedSource = AppLanguage(rawValue: defaults.string(forKey: "sourceLang") ?? "") ?? .russian
        var savedTarget = AppLanguage(rawValue: defaults.string(forKey: "targetLang") ?? "") ?? .turkish
        if savedTarget == savedSource {
            savedTarget = savedSource == .turkish ? .english : .turkish
        }
        source = savedSource
        target = savedTarget
    }

    func key(text: String, source: AppLanguage, target: AppLanguage) -> String {
        "\(source.rawValue)|\(target.rawValue)|\(text)"
    }

    func setSource(_ language: AppLanguage) {
        guard language != source else { return }
        if language == target { target = source }
        source = language
        persist()
    }

    func setTarget(_ language: AppLanguage) {
        guard language != target else { return }
        if language == source { source = target }
        target = language
        persist()
    }

    func swapLanguages() {
        let oldSource = source
        source = target
        target = oldSource
        if !outputText.isEmpty {
            let oldInput = inputText
            inputText = outputText
            outputText = oldInput
        }
        currentRecord = nil
        persist()
    }

    func clear() {
        inputText = ""
        outputText = ""
        currentRecord = nil
        lastTranslatedKey = ""
    }

    /// Geçmişteki bir kaydı çeviri ekranında açar.
    func open(_ record: TranslationRecord) {
        guard let s = record.source, let t = record.target else { return }
        currentRecord = record
        lastTranslatedKey = key(text: record.sourceText.trimmed, source: s, target: t)
        source = s
        target = t
        inputText = record.sourceText
        outputText = record.translatedText
        persist()
        selectedTab = .translate
    }

    private func persist() {
        UserDefaults.standard.set(source.rawValue, forKey: "sourceLang")
        UserDefaults.standard.set(target.rawValue, forKey: "targetLang")
    }
}
