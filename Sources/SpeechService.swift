import Foundation
import AVFoundation

// MARK: - Multilingual Voiceover / TTS Service (ID, EN, KO)

final class SpeechService {
    static let shared = SpeechService()
    private init() {}

    struct VoiceRenderResult {
        let fileName: String
        let durationSeconds: Double
    }

    func synthesizeVoice(
        text: String,
        language: AppLanguage,
        mode: VoiceEngineMode,
        geminiAPIKey: String
    ) async -> VoiceRenderResult? {
        let cleanText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanText.isEmpty else { return nil }

        // 1. Try Gemini Neural TTS if configured
        if (mode == .autoGeminiWithIOSFallback || mode == .geminiTTSOnly), !geminiAPIKey.isEmpty {
            do {
                let wavData = try await GeminiService.shared.generateTTSWav(
                    text: cleanText,
                    language: language,
                    apiKey: geminiAPIKey
                )
                let fileName = "voice_gemini_\(UUID().uuidString).wav"
                let url = AnimebotStorage.assetURL(for: fileName)
                try wavData.write(to: url)
                let duration = await audioDuration(at: url)
                if duration > 0.4 {
                    return VoiceRenderResult(fileName: fileName, durationSeconds: duration)
                }
            } catch {
                if mode == .geminiTTSOnly {
                    return nil
                }
            }
        }

        // 2. Native iOS AVSpeechSynthesizer offline buffer rendering (ID / EN / KO)
        if let result = await renderWithAppleSpeech(text: cleanText, language: language) {
            return result
        }

        return nil
    }

    // MARK: - Apple Native AVSpeechSynthesizer File Export

    private func renderWithAppleSpeech(text: String, language: AppLanguage) async -> VoiceRenderResult? {
        let fileName = "voice_ios_\(UUID().uuidString).caf"
        let outputURL = AnimebotStorage.assetURL(for: fileName)

        let success: Bool = await withCheckedContinuation { continuation in
            let runner = SpeechBufferWriter(text: text, language: language, outputURL: outputURL)
            runner.start { ok in
                continuation.resume(returning: ok)
            }
        }

        guard success else { return nil }
        let duration = await audioDuration(at: outputURL)
        guard duration > 0.3 else { return nil }
        return VoiceRenderResult(fileName: fileName, durationSeconds: duration)
    }

    private func audioDuration(at url: URL) async -> Double {
        let asset = AVURLAsset(url: url)
        do {
            let cmDuration = try await asset.load(.duration)
            let secs = CMTimeGetSeconds(cmDuration)
            return secs.isFinite && secs > 0 ? secs : 0
        } catch {
            return 0
        }
    }
}

// MARK: - Internal AVSpeechSynthesizer Buffer Writer

private final class SpeechBufferWriter: NSObject, AVSpeechSynthesizerDelegate {
    private let text: String
    private let language: AppLanguage
    private let outputURL: URL
    private let synthesizer = AVSpeechSynthesizer()
    private var audioFile: AVAudioFile?
    private var completion: ((Bool) -> Void)?
    private var isFinished = false
    private let lock = NSLock()
    private var selfRetain: SpeechBufferWriter?

    init(text: String, language: AppLanguage, outputURL: URL) {
        self.text = text
        self.language = language
        self.outputURL = outputURL
        super.init()
        self.synthesizer.delegate = self
    }

    func start(completion: @escaping (Bool) -> Void) {
        self.completion = completion
        self.selfRetain = self

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = Self.bestVoice(for: language)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.98
        utterance.pitchMultiplier = 1.04
        utterance.volume = 1.0

        // Safety timeout so continuation can never stall indefinitely
        DispatchQueue.global().asyncAfter(deadline: .now() + 25.0) { [weak self] in
            self?.finish(success: self?.audioFile != nil)
        }

        synthesizer.write(utterance) { [weak self] buffer in
            guard let self = self else { return }
            guard let pcm = buffer as? AVAudioPCMBuffer else { return }
            if pcm.frameLength == 0 {
                self.finish(success: self.audioFile != nil)
                return
            }

            self.lock.lock()
            defer { self.lock.unlock() }
            do {
                if self.audioFile == nil {
                    self.audioFile = try AVAudioFile(
                        forWriting: self.outputURL,
                        settings: pcm.format.settings,
                        commonFormat: pcm.format.commonFormat,
                        interleaved: pcm.format.isInterleaved
                    )
                }
                try self.audioFile?.write(from: pcm)
            } catch {
                // Ignore individual write hiccup
            }
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        finish(success: audioFile != nil)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        finish(success: false)
    }

    private func finish(success: Bool) {
        lock.lock()
        if isFinished {
            lock.unlock()
            return
        }
        isFinished = true
        audioFile = nil
        let cb = completion
        completion = nil
        lock.unlock()

        cb?(success)
        selfRetain = nil
    }

    private static func bestVoice(for language: AppLanguage) -> AVSpeechSynthesisVoice? {
        let targetPrefix = language.rawValue // "id", "en", "ko"
        let allVoices = AVSpeechSynthesisVoice.speechVoices()
        let matching = allVoices.filter { $0.language.lowercased().hasPrefix(targetPrefix) }

        if let premium = matching.first(where: { $0.quality == .premium }) {
            return premium
        }
        if let enhanced = matching.first(where: { $0.quality == .enhanced }) {
            return enhanced
        }
        return AVSpeechSynthesisVoice(language: language.bcp47Code) ?? matching.first
    }
}
