import AVFoundation
import Speech
import SwiftUI

/// Mikrofondan konuşmayı yazıya çevirir. Dil destekliyorsa tamamen cihaz üzerinde çalışır.
final class SpeechRecognizer: ObservableObject {
    @Published private(set) var transcript = ""
    @Published private(set) var isRecording = false
    @Published var errorMessage: String?

    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var recognizer: SFSpeechRecognizer?
    private var silenceWork: DispatchWorkItem?

    /// Konuşma bittikten sonra kaydın kendiliğinden duracağı süre.
    private let silenceTimeout: TimeInterval = 2.0

    static func isOfflineAvailable(for language: AppLanguage) -> Bool {
        SFSpeechRecognizer(locale: language.speechLocale)?.supportsOnDeviceRecognition ?? false
    }

    func toggle(language: AppLanguage) {
        if isRecording {
            stop()
        } else {
            start(language: language)
        }
    }

    func start(language: AppLanguage) {
        errorMessage = nil
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                guard status == .authorized else {
                    self.errorMessage = "Konuşma tanıma izni yok. iPhone Ayarlar › Çevirmen bölümünden izin verebilirsin."
                    return
                }
                AVAudioApplication.requestRecordPermission { granted in
                    DispatchQueue.main.async {
                        guard granted else {
                            self.errorMessage = "Mikrofon izni yok. iPhone Ayarlar › Çevirmen bölümünden izin verebilirsin."
                            return
                        }
                        self.begin(language: language)
                    }
                }
            }
        }
    }

    func stop() {
        silenceWork?.cancel()
        silenceWork = nil
        request?.endAudio()
        stopEngine()
        isRecording = false
    }

    private func begin(language: AppLanguage) {
        resetTask()

        guard let recognizer = SFSpeechRecognizer(locale: language.speechLocale) else {
            errorMessage = "\(language.name) için ses tanıma bu cihazda yok."
            return
        }
        guard recognizer.isAvailable else {
            errorMessage = "\(language.name) ses tanıma şu an kullanılamıyor. Çevrimdışı kullanım için Ayarlar sekmesindeki ipuçlarına bak."
            return
        }
        self.recognizer = recognizer

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }
        self.request = request

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let inputNode = audioEngine.inputNode
            let format = inputNode.outputFormat(forBus: 0)
            inputNode.removeTap(onBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak request] buffer, _ in
                request?.append(buffer)
            }
            audioEngine.prepare()
            try audioEngine.start()
        } catch {
            errorMessage = "Mikrofon başlatılamadı: \(error.localizedDescription)"
            stopEngine()
            return
        }

        transcript = ""
        isRecording = true

        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            DispatchQueue.main.async {
                guard let self else { return }
                if let result {
                    self.transcript = result.bestTranscription.formattedString
                    if result.isFinal {
                        self.finish()
                        return
                    }
                    self.scheduleSilenceStop()
                }
                if error != nil {
                    self.finish()
                }
            }
        }
    }

    private func scheduleSilenceStop() {
        silenceWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.stop()
        }
        silenceWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + silenceTimeout, execute: work)
    }

    private func finish() {
        silenceWork?.cancel()
        silenceWork = nil
        stopEngine()
        request = nil
        task = nil
        isRecording = false
    }

    private func resetTask() {
        task?.cancel()
        task = nil
        request = nil
        stopEngine()
    }

    private func stopEngine() {
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        audioEngine.inputNode.removeTap(onBus: 0)
    }
}
