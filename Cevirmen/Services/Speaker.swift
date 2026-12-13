import AVFoundation
import SwiftUI

/// Cihaz üzerindeki (çevrimdışı) seslerle metni sesli okur.
final class Speaker: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published private(set) var isSpeaking = false

    private let synthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String, language: AppLanguage) {
        let clean = text.trimmed
        guard !clean.isEmpty else { return }
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)

        let utterance = AVSpeechUtterance(string: clean)
        utterance.voice = Speaker.bestVoice(for: language)
        let storedRate = UserDefaults.standard.object(forKey: "speechRate") as? Double ?? 0.5
        utterance.rate = Float(storedRate)
        synthesizer.speak(utterance)
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }

    /// Dil için yüklü en kaliteli sesi seçer (Premium > Gelişmiş > Varsayılan).
    static func bestVoice(for language: AppLanguage) -> AVSpeechSynthesisVoice? {
        let all = AVSpeechSynthesisVoice.speechVoices().filter { voice in
            voice.language.hasPrefix(language.rawValue)
                && !voice.voiceTraits.contains(.isNoveltyVoice)
        }
        let exact = all.filter { $0.language == language.regionCode }
        let pool = exact.isEmpty ? all : exact
        if let best = pool.max(by: { $0.quality.rawValue < $1.quality.rawValue }) {
            return best
        }
        return AVSpeechSynthesisVoice(language: language.regionCode)
    }

    static func qualityDescription(for language: AppLanguage) -> String {
        guard let voice = bestVoice(for: language) else { return "Ses yok" }
        switch voice.quality {
        case .premium: return "\(voice.name) · Premium"
        case .enhanced: return "\(voice.name) · Gelişmiş"
        default: return "\(voice.name) · Standart"
        }
    }

    // MARK: AVSpeechSynthesizerDelegate

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isSpeaking = true }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isSpeaking = false }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isSpeaking = false }
    }
}
