import Foundation
import Translation

/// Çok satırlı metni satır satır (toplu) çevirir, satır düzenini korur.
enum LineTranslator {
    static func translate(_ text: String, with session: TranslationSession) async throws -> String {
        let lines = text.components(separatedBy: "\n")
        var requests: [TranslationSession.Request] = []
        for (index, line) in lines.enumerated() {
            let clean = line.trimmed
            if !clean.isEmpty {
                requests.append(TranslationSession.Request(sourceText: clean, clientIdentifier: String(index)))
            }
        }

        if requests.count <= 1 {
            let response = try await session.translate(text.trimmed)
            return response.targetText
        }

        let responses = try await session.translations(from: requests)
        var output = Array(repeating: "", count: lines.count)
        for response in responses {
            if let id = response.clientIdentifier, let index = Int(id), index < output.count {
                output[index] = response.targetText
            }
        }
        return output.joined(separator: "\n")
    }
}
