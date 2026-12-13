import Foundation
import SwiftData

/// Geçmişte ve favorilerde saklanan tek bir çeviri.
@Model
final class TranslationRecord {
    var sourceText: String
    var translatedText: String
    var sourceLang: String
    var targetLang: String
    var date: Date
    var isFavorite: Bool

    init(sourceText: String,
         translatedText: String,
         sourceLang: String,
         targetLang: String,
         date: Date = .now,
         isFavorite: Bool = false) {
        self.sourceText = sourceText
        self.translatedText = translatedText
        self.sourceLang = sourceLang
        self.targetLang = targetLang
        self.date = date
        self.isFavorite = isFavorite
    }

    var source: AppLanguage? { AppLanguage(rawValue: sourceLang) }
    var target: AppLanguage? { AppLanguage(rawValue: targetLang) }
}
