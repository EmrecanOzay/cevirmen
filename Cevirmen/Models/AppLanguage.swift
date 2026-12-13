import Foundation

/// Uygulamanın desteklediği üç dil.
enum AppLanguage: String, CaseIterable, Identifiable {
    case turkish = "tr"
    case english = "en"
    case russian = "ru"

    var id: String { rawValue }

    var name: String {
        switch self {
        case .turkish: return "Türkçe"
        case .english: return "İngilizce"
        case .russian: return "Rusça"
        }
    }

    var flag: String {
        switch self {
        case .turkish: return "🇹🇷"
        case .english: return "🇬🇧"
        case .russian: return "🇷🇺"
        }
    }

    /// Ses tanıma, seslendirme ve metin okuma için bölgeli kod.
    var regionCode: String {
        switch self {
        case .turkish: return "tr-TR"
        case .english: return "en-US"
        case .russian: return "ru-RU"
        }
    }

    /// Apple Translation çerçevesinin kullandığı dil.
    var localeLanguage: Locale.Language { Locale.Language(identifier: rawValue) }

    var speechLocale: Locale { Locale(identifier: regionCode) }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
