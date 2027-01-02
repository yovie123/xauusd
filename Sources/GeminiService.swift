import Foundation
import UIKit

// MARK: - Gemini Service Errors

enum GeminiError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case apiError(Int, String)
    case emptyResponse
    case invalidJSON(String)
    case noImageReturned
    case noAudioReturned

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Gemini API Key belum diisi. Buka Pengaturan -> Ambil Kunci Gemini di AI Studio."
        case .invalidURL:
            return "URL API Gemini tidak valid."
        case .apiError(let code, let msg):
            return "Gemini API Error (\(code)): \(msg)"
        case .emptyResponse:
            return "Gemini tidak mengembalikan teks."
        case .invalidJSON(let detail):
            return "Format storyboard JSON tidak terbaca: \(detail)"
        case .noImageReturned:
            return "Gemini Image tidak mengembalikan gambar."
        case .noAudioReturned:
            return "Gemini TTS tidak mengembalikan audio."
        }
    }
}

// MARK: - Gemini REST Client

final class GeminiService {
    static let shared = GeminiService()
    private init() {}

    private let baseEndpoint = "https://generativelanguage.googleapis.com/v1beta/models"

    // MARK: 1. Generate 3D Cartoon Storyboard & Asset Search Plan

    func generateStoryboard(
        userPrompt: String,
        language: AppLanguage,
        style: CartoonStyle3D,
        aspectRatio: AspectRatioMode,
        sceneCount: Int,
        contentMode: ContentMode = .storyCartoon,
        model: String,
        apiKey: String
    ) async throws -> GeminiStoryboardPayload {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw GeminiError.missingAPIKey }

        let safeScenes = max(2, min(8, sceneCount))
        let modeDirective: String
        switch contentMode {
        case .storyCartoon:
            modeDirective = """
            You are Animebot, an award-winning autonomous 3D cartoon animation director.
            Your job is to turn the user's request into a complete, production-ready 3D cartoon video storyboard with automatic asset search terms.
            """
        case .songMusicVideo:
            modeDirective = """
            You are Animebot, an award-winning 3D animated Music Video (MV) director and cross-language lyric adapter.
            The user may give a song title, theme, or lyrics in ANY language (for example an Indonesian song), and wants it transformed into a 3D animated cartoon music video in the target language (\(language.displayName)).
            Adapt and translate the song's emotional story and poetic lines naturally into \(language.promptLanguageInstruction) so every scene's "narration" reads like expressive musical/poetic subtitle lines that fit a cinematic 3D cartoon MV!
            """
        }

        let systemPrompt = """
        \(modeDirective)

        STRICT RULES:
        1. Write "title" and every scene's "narration" in: \(language.promptLanguageInstruction).
        2. Keep each scene's narration punchy, vivid, and 1 to 2 short sentences (about 12 to 24 words) so it sounds dynamic as a cartoon voiceover.
        3. Create a detailed "characterSheet" in English describing the main character(s)' exact 3D appearance (species/age, hair/fur color, eyes, outfit colors, accessories) so every scene stays visually consistent.
        4. Every scene's "visualPrompt3D" MUST be in English, include the main character appearance from characterSheet, specify the 3D style (\(style.promptDescriptor)), mention composition (\(aspectRatio.promptHint)), and NEVER ask for text/letters inside the image.
        5. Every scene's "stockKeywords" MUST be 2 to 4 concise English keywords for autonomous stock media lookup (e.g., "cartoon space rocket planet").
        6. "cameraMotion" MUST be one of: "zoom_in", "zoom_out", "pan_left", "pan_right", "diagonal_drift".
        7. "musicMood" MUST be one of: "cheerful", "epic", "cozy", "mystery", "cute".
        8. Produce exactly \(safeScenes) scenes with a clear beginning, fun middle, and memorable ending.
        9. Return ONLY valid JSON matching this exact schema:
        {
          "title": "Short catchy title",
          "characterSheet": "Detailed English 3D character description",
          "musicMood": "cheerful",
          "scenes": [
            {
              "title": "Scene 1 short label",
              "narration": "Spoken narration in target language",
              "visualPrompt3D": "Detailed English 3D CGI render prompt",
              "stockKeywords": "english search keywords",
              "cameraMotion": "zoom_in"
            }
          ]
        }
        """

        let body: [String: Any] = [
            "systemInstruction": [
                "parts": [["text": systemPrompt]]
            ],
            "contents": [
                [
                    "role": "user",
                    "parts": [["text": "Create a \(safeScenes)-scene 3D cartoon video about: \(userPrompt)"]]
                ]
            ],
            "generationConfig": [
                "temperature": 0.85,
                "responseMimeType": "application/json"
            ]
        ]

        let candidatesToTry = Array(Set([model, "gemini-2.5-flash", "gemini-2.0-flash"]))
        var orderedModels = [model]
        for fallback in ["gemini-2.5-flash", "gemini-2.0-flash"] where fallback != model && candidatesToTry.contains(fallback) {
            orderedModels.append(fallback)
        }

        var lastError: Error = GeminiError.emptyResponse

        for candidateModel in orderedModels {
            do {
                let data = try await postJSON(model: candidateModel, apiKey: key, body: body, timeout: 60)
                let rawText = try extractFirstText(from: data)
                let cleaned = stripJSONFences(rawText)
                guard let jsonData = cleaned.data(using: .utf8) else {
                    throw GeminiError.invalidJSON("UTF-8 decode failed")
                }
                let decoded = try JSONDecoder().decode(GeminiStoryboardPayload.self, from: jsonData)
                if decoded.scenes.isEmpty {
                    throw GeminiError.invalidJSON("Scenes array is empty")
                }
                return decoded
            } catch {
                lastError = error
            }
        }

        throw lastError
    }

    // MARK: 1B. Generate Fresh Viral 3D Cartoon Video Ideas (AI Brainstormer)

    func generateVideoIdeas(
        category: IdeaCategory,
        topicHint: String,
        language: AppLanguage,
        model: String,
        apiKey: String
    ) async throws -> [AIVideoIdea] {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw GeminiError.missingAPIKey }

        let hintLine = topicHint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Pick creative, original, viral-worthy concepts."
            : "Incorporate or be inspired by this user topic hint: \(topicHint)."

        let systemPrompt = """
        You are Animebot's creative 3D cartoon content strategist.
        Brainstorm 5 fresh, catchy, high-retention 3D animated cartoon video ideas tailored for TikTok, YouTube Shorts, Reels, or YouTube.

        RULES:
        1. Write "title", "hook", and "fullPrompt" in: \(language.promptLanguageInstruction).
        2. Category focus: \(category.promptTopicDescription).
        3. \(hintLine)
        4. "hook" must be an irresistible 1-sentence opening line (3-second hook) that grabs attention immediately.
        5. "fullPrompt" must be a ready-to-use 1 to 2 sentence video command describing the 3D characters, setting, fun plot, and twist/ending.
        6. "suggestedStyle" MUST be one of: "pixar3d", "anime3d", "chibi3d", "cyberpunk3d", "clay3d".
        7. Return ONLY valid JSON matching:
        {
          "ideas": [
            {
              "title": "Catchy short title",
              "hook": "Attention-grabbing opening hook",
              "fullPrompt": "Ready-to-run 3D cartoon story command",
              "suggestedStyle": "pixar3d"
            }
          ]
        }
        """

        let body: [String: Any] = [
            "systemInstruction": [
                "parts": [["text": systemPrompt]]
            ],
            "contents": [
                [
                    "role": "user",
                    "parts": [["text": "Generate 5 fresh 3D cartoon video ideas right now (random seed: \(Int.random(in: 1000...99999)))."]]
                ]
            ],
            "generationConfig": [
                "temperature": 1.0,
                "responseMimeType": "application/json"
            ]
        ]

        var orderedModels = [model]
        for fallback in ["gemini-2.5-flash", "gemini-2.0-flash"] where fallback != model {
            orderedModels.append(fallback)
        }

        var lastError: Error = GeminiError.emptyResponse

        for candidateModel in orderedModels {
            do {
                let data = try await postJSON(model: candidateModel, apiKey: key, body: body, timeout: 45)
                let rawText = try extractFirstText(from: data)
                let cleaned = stripJSONFences(rawText)
                guard let jsonData = cleaned.data(using: .utf8) else {
                    throw GeminiError.invalidJSON("UTF-8 decode failed")
                }
                let decoded = try JSONDecoder().decode(GeminiIdeasPayload.self, from: jsonData)
                let mapped = decoded.ideas.map {
                    AIVideoIdea(
                        title: $0.title,
                        hook: $0.hook,
                        fullPrompt: $0.fullPrompt,
                        suggestedStyleRaw: $0.suggestedStyle
                    )
                }
                if !mapped.isEmpty {
                    return mapped
                }
            } catch {
                lastError = error
            }
        }

        throw lastError
    }

    // MARK: 2. Generate 3D Cartoon Image via Gemini Native Image Generation

    func generate3DImage(
        prompt: String,
        characterSheet: String,
        style: CartoonStyle3D,
        aspectRatio: AspectRatioMode,
        apiKey: String
    ) async throws -> Data {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw GeminiError.missingAPIKey }

        let fullPrompt = """
        Generate a single stunning 3D cartoon movie frame.
        Visual Style: \(style.promptDescriptor).
        Framing: \(aspectRatio.promptHint).
        Character Consistency Reference: \(characterSheet).
        Scene Action: \(prompt).
        Important: No text, no watermark, no speech bubbles, clean 3D CGI animation frame.
        """

        let body: [String: Any] = [
            "contents": [
                [
                    "parts": [["text": fullPrompt]]
                ]
            ],
            "generationConfig": [
                "responseModalities": ["IMAGE", "TEXT"]
            ]
        ]

        let imageModels = [
            "gemini-2.5-flash-image",
            "gemini-2.0-flash-exp-image-generation"
        ]

        var lastError: Error = GeminiError.noImageReturned

        for imgModel in imageModels {
            do {
                let data = try await postJSON(model: imgModel, apiKey: key, body: body, timeout: 90)
                if let imageData = extractInlineBinaryData(from: data, mimePrefix: "image/") {
                    return imageData
                }
            } catch {
                lastError = error
            }
        }

        throw lastError
    }

    // MARK: 3. Generate Expressive Voiceover via Gemini TTS (PCM 24kHz -> WAV)

    func generateTTSWav(
        text: String,
        language: AppLanguage,
        apiKey: String
    ) async throws -> Data {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw GeminiError.missingAPIKey }

        let voiceName: String
        switch language {
        case .indonesian: voiceName = "Aoede"
        case .english: voiceName = "Puck"
        case .korean: voiceName = "Kore"
        }

        let body: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": "Read this cartoon narration expressively and clearly: \(text)"]
                    ]
                ]
            ],
            "generationConfig": [
                "responseModalities": ["AUDIO"],
                "speechConfig": [
                    "voiceConfig": [
                        "prebuiltVoiceConfig": [
                            "voiceName": voiceName
                        ]
                    ]
                ]
            ]
        ]

        let data = try await postJSON(
            model: "gemini-2.5-flash-preview-tts",
            apiKey: key,
            body: body,
            timeout: 45
        )

        guard let (rawAudio, mimeType) = extractInlineAudio(from: data) else {
            throw GeminiError.noAudioReturned
        }

        // If already WAV/MP3/MPEG, return directly; otherwise wrap raw L16 PCM 24kHz mono in WAV header
        if mimeType.lowercased().contains("wav") {
            return rawAudio
        }
        return Self.wrapPCMAsWAV(pcmData: rawAudio, sampleRate: 24000, channels: 1, bitsPerSample: 16)
    }

    // MARK: - Networking Helpers

    private func postJSON(model: String, apiKey: String, body: [String: Any], timeout: TimeInterval) async throws -> Data {
        let encodedKey = apiKey.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? apiKey
        guard let url = URL(string: "\(baseEndpoint)/\(model):generateContent?key=\(encodedKey)") else {
            throw GeminiError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = timeout
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw GeminiError.emptyResponse
        }
        if !(200...299).contains(http.statusCode) {
            let errMessage = parseAPIErrorMessage(from: data) ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode)
            throw GeminiError.apiError(http.statusCode, errMessage)
        }
        return data
    }

    private func parseAPIErrorMessage(from data: Data) -> String? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let err = obj["error"] as? [String: Any],
              let msg = err["message"] as? String else {
            return nil
        }
        return msg
    }

    private func extractFirstText(from data: Data) throws -> String {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = obj["candidates"] as? [[String: Any]],
              let first = candidates.first,
              let content = first["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]] else {
            throw GeminiError.emptyResponse
        }

        let joined = parts.compactMap { $0["text"] as? String }.joined(separator: "\n")
        guard !joined.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw GeminiError.emptyResponse
        }
        return joined
    }

    private func extractInlineBinaryData(from data: Data, mimePrefix: String) -> Data? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = obj["candidates"] as? [[String: Any]] else {
            return nil
        }

        for candidate in candidates {
            guard let content = candidate["content"] as? [String: Any],
                  let parts = content["parts"] as? [[String: Any]] else { continue }
            for part in parts {
                if let inlineData = (part["inlineData"] as? [String: Any]) ?? (part["inline_data"] as? [String: Any]),
                   let b64 = inlineData["data"] as? String {
                    let mime = (inlineData["mimeType"] as? String) ?? (inlineData["mime_type"] as? String) ?? ""
                    if mime.isEmpty || mime.lowercased().hasPrefix(mimePrefix) {
                        if let decoded = Data(base64Encoded: b64) {
                            return decoded
                        }
                    }
                }
            }
        }
        return nil
    }

    private func extractInlineAudio(from data: Data) -> (Data, String)? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = obj["candidates"] as? [[String: Any]] else {
            return nil
        }

        for candidate in candidates {
            guard let content = candidate["content"] as? [String: Any],
                  let parts = content["parts"] as? [[String: Any]] else { continue }
            for part in parts {
                if let inlineData = (part["inlineData"] as? [String: Any]) ?? (part["inline_data"] as? [String: Any]),
                   let b64 = inlineData["data"] as? String,
                   let decoded = Data(base64Encoded: b64) {
                    let mime = (inlineData["mimeType"] as? String) ?? (inlineData["mime_type"] as? String) ?? "audio/L16"
                    return (decoded, mime)
                }
            }
        }
        return nil
    }

    private func stripJSONFences(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("```json") {
            text = String(text.dropFirst(7))
        } else if text.hasPrefix("```") {
            text = String(text.dropFirst(3))
        }
        if text.hasSuffix("```") {
            text = String(text.dropLast(3))
        }
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)

        if let firstBrace = text.firstIndex(of: "{"),
           let lastBrace = text.lastIndex(of: "}") {
            return String(text[firstBrace...lastBrace])
        }
        return text
    }

    static func wrapPCMAsWAV(pcmData: Data, sampleRate: UInt32, channels: UInt16, bitsPerSample: UInt16) -> Data {
        let byteRate = sampleRate * UInt32(channels) * UInt32(bitsPerSample / 8)
        let blockAlign = channels * (bitsPerSample / 8)
        let dataSize = UInt32(pcmData.count)
        let chunkSize = 36 + dataSize

        var header = Data()
        header.append("RIFF".data(using: .ascii)!)
        header.append(littleEndian: chunkSize)
        header.append("WAVE".data(using: .ascii)!)
        header.append("fmt ".data(using: .ascii)!)
        header.append(littleEndian: UInt32(16))
        header.append(littleEndian: UInt16(1)) // PCM
        header.append(littleEndian: channels)
        header.append(littleEndian: sampleRate)
        header.append(littleEndian: byteRate)
        header.append(littleEndian: blockAlign)
        header.append(littleEndian: bitsPerSample)
        header.append("data".data(using: .ascii)!)
        header.append(littleEndian: dataSize)
        header.append(pcmData)
        return header
    }
}

private extension Data {
    mutating func append<T: FixedWidthInteger>(littleEndian value: T) {
        var le = value.littleEndian
        Swift.withUnsafeBytes(of: &le) { ptr in
            self.append(contentsOf: ptr)
        }
    }
}
