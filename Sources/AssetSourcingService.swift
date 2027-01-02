import Foundation
import UIKit

// MARK: - Autonomous Asset Sourcing Service (3D AI + Internet Stock + Procedural Cartoon BGM)

final class AssetSourcingService {
    static let shared = AssetSourcingService()
    private init() {}

    struct SourcedVisual {
        let fileName: String
        let sourceTag: String
    }

    // MARK: 1. Source Visual Asset for a Scene

    func sourceVisual(
        for scene: StoryScene,
        characterSheet: String,
        style: CartoonStyle3D,
        aspectRatio: AspectRatioMode,
        mode: AssetSourceMode,
        geminiAPIKey: String,
        pixabayAPIKey: String
    ) async -> SourcedVisual {
        // 1) Stock search priority mode
        if mode == .stockSearchAuto {
            if let stock = await searchStockImage(keywords: scene.stockKeywords, pixabayKey: pixabayAPIKey) {
                return stock
            }
        }

        // 2) Gemini 3D Image Generation
        if (mode == .auto3DHybrid || mode == .geminiImageOnly), !geminiAPIKey.isEmpty {
            do {
                let imgData = try await GeminiService.shared.generate3DImage(
                    prompt: scene.visualPrompt3D,
                    characterSheet: characterSheet,
                    style: style,
                    aspectRatio: aspectRatio,
                    apiKey: geminiAPIKey
                )
                if let saved = saveImageData(imgData) {
                    return SourcedVisual(fileName: saved, sourceTag: "Gemini 3D")
                }
            } catch {
                if mode == .geminiImageOnly {
                    // Still fall back gracefully to stylized placeholder only if forced, or try Pollinations
                }
            }
        }

        // 3) Free 3D AI Image Generator Fallback (Pollinations Flux 3D - no API key required)
        if mode != .geminiImageOnly {
            if let poll = await fetchPollinations3DImage(
                prompt: "\(style.promptDescriptor), \(characterSheet), \(scene.visualPrompt3D), \(aspectRatio.promptHint)",
                aspectRatio: aspectRatio,
                seed: abs(scene.id.hashValue % 999_999)
            ) {
                return poll
            }
        }

        // 4) Secondary Stock Search (Wikimedia Commons — 100% free, zero API key)
        if let wiki = await searchWikimediaImage(keywords: scene.stockKeywords) {
            return wiki
        }

        // 5) Always-available On-Device Stylized 3D Backdrop Card (guarantees pipeline never deadlocks)
        let fallbackFile = generateStylizedFallbackBackdrop(
            title: scene.title,
            aspectRatio: aspectRatio,
            sceneIndex: scene.index
        )
        return SourcedVisual(fileName: fallbackFile, sourceTag: "3D Backdrop")
    }

    // MARK: 2. Pollinations 3D Flux Free Generator

    private func fetchPollinations3DImage(
        prompt: String,
        aspectRatio: AspectRatioMode,
        seed: Int
    ) async -> SourcedVisual? {
        let trimmedPrompt = String(prompt.prefix(480))
        guard let encoded = trimmedPrompt.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else {
            return nil
        }
        let dims = aspectRatio.imageDimensions
        let urlString = "https://image.pollinations.ai/prompt/\(encoded)?width=\(dims.width)&height=\(dims.height)&model=flux&nologo=true&seed=\(seed)"
        guard let url = URL(string: urlString) else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 55
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  data.count > 4096,
                  UIImage(data: data) != nil,
                  let fileName = saveImageData(data) else {
                return nil
            }
            return SourcedVisual(fileName: fileName, sourceTag: "AI 3D Free")
        } catch {
            return nil
        }
    }

    // MARK: 3. Autonomous Stock Search (Pixabay + Wikimedia Commons)

    private func searchStockImage(keywords: String, pixabayKey: String) async -> SourcedVisual? {
        let trimmedKey = pixabayKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedKey.isEmpty {
            if let pix = await searchPixabayImage(keywords: keywords, apiKey: trimmedKey) {
                return pix
            }
        }
        return await searchWikimediaImage(keywords: keywords)
    }

    private func searchPixabayImage(keywords: String, apiKey: String) async -> SourcedVisual? {
        guard let q = keywords.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://pixabay.com/api/?key=\(apiKey)&q=\(q)&image_type=illustration&safesearch=true&per_page=5") else {
            return nil
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let hits = obj["hits"] as? [[String: Any]],
                  let first = hits.randomElement(),
                  let imgURLStr = first["largeImageURL"] as? String,
                  let imgURL = URL(string: imgURLStr) else {
                return nil
            }
            let (imgData, _) = try await URLSession.shared.data(from: imgURL)
            guard UIImage(data: imgData) != nil, let fileName = saveImageData(imgData) else { return nil }
            return SourcedVisual(fileName: fileName, sourceTag: "Pixabay Auto")
        } catch {
            return nil
        }
    }

    private func searchWikimediaImage(keywords: String) async -> SourcedVisual? {
        guard let q = "\(keywords) cartoon illustration".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://commons.wikimedia.org/w/api.php?action=query&generator=search&gsrnamespace=6&gsrsearch=\(q)&gsrlimit=5&prop=imageinfo&iiprop=url&iiurlwidth=1024&format=json") else {
            return nil
        }
        var request = URLRequest(url: url)
        request.setValue("AnimebotIOS/1.0", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 20

        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            guard let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let query = obj["query"] as? [String: Any],
                  let pages = query["pages"] as? [String: [String: Any]] else {
                return nil
            }
            for (_, page) in pages {
                if let infos = page["imageinfo"] as? [[String: Any]],
                   let thumb = (infos.first?["thumburl"] as? String) ?? (infos.first?["url"] as? String),
                   let imgURL = URL(string: thumb) {
                    var imgReq = URLRequest(url: imgURL)
                    imgReq.setValue("AnimebotIOS/1.0", forHTTPHeaderField: "User-Agent")
                    let (imgData, _) = try await URLSession.shared.data(for: imgReq)
                    if UIImage(data: imgData) != nil, let fileName = saveImageData(imgData) {
                        return SourcedVisual(fileName: fileName, sourceTag: "Web Auto")
                    }
                }
            }
        } catch {
            return nil
        }
        return nil
    }

    // MARK: 4. Save Image Helper

    func saveImageData(_ data: Data) -> String? {
        guard let image = UIImage(data: data),
              let jpeg = image.jpegData(compressionQuality: 0.92) else {
            return nil
        }
        let fileName = "scene_\(UUID().uuidString).jpg"
        let dest = AnimebotStorage.assetURL(for: fileName)
        do {
            try jpeg.write(to: dest)
            return fileName
        } catch {
            return nil
        }
    }

    // MARK: 5. Procedural On-Device 3D Stylized Backdrop Fallback

    private func generateStylizedFallbackBackdrop(title: String, aspectRatio: AspectRatioMode, sceneIndex: Int) -> String {
        let size = aspectRatio.renderSize
        let renderer = UIGraphicsImageRenderer(size: size)
        let palettes: [(UIColor, UIColor)] = [
            (UIColor(red: 0.14, green: 0.11, blue: 0.38, alpha: 1), UIColor(red: 0.05, green: 0.55, blue: 0.72, alpha: 1)),
            (UIColor(red: 0.36, green: 0.10, blue: 0.42, alpha: 1), UIColor(red: 0.92, green: 0.34, blue: 0.46, alpha: 1)),
            (UIColor(red: 0.07, green: 0.25, blue: 0.44, alpha: 1), UIColor(red: 0.16, green: 0.68, blue: 0.55, alpha: 1)),
            (UIColor(red: 0.28, green: 0.16, blue: 0.48, alpha: 1), UIColor(red: 0.95, green: 0.56, blue: 0.22, alpha: 1))
        ]
        let pair = palettes[sceneIndex % palettes.count]

        let img = renderer.image { ctx in
            let cg = ctx.cgContext
            let colors = [pair.0.cgColor, pair.1.cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                cg.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 0, y: 0),
                    end: CGPoint(x: size.width, y: size.height),
                    options: []
                )
            }
            // Soft 3D bokeh orbs
            for i in 0..<8 {
                let radius = CGFloat(60 + (i * 25))
                let cx = CGFloat((i * 197 + sceneIndex * 113) % Int(size.width))
                let cy = CGFloat((i * 263 + sceneIndex * 89) % Int(size.height))
                cg.setFillColor(UIColor.white.withAlphaComponent(0.08).cgColor)
                cg.fillEllipse(in: CGRect(x: cx - radius, y: cy - radius, width: radius * 2, height: radius * 2))
            }
        }

        let fileName = "backdrop_\(UUID().uuidString).jpg"
        let url = AnimebotStorage.assetURL(for: fileName)
        if let data = img.jpegData(compressionQuality: 0.9) {
            try? data.write(to: url)
        }
        return fileName
    }

    // MARK: 6. Built-In Procedural Cartoon BGM Synthesizer (100% Copyright-Free, Works Offline)

    func synthesizeCartoonBGM(mood: MusicMood, durationSeconds: Double) -> URL? {
        let sampleRate = 22050
        let totalSeconds = max(6.0, durationSeconds + 1.5)
        let frameCount = Int(totalSeconds * Double(sampleRate))

        // Chord progressions (MIDI note numbers) per mood
        let chords: [[Double]]
        let tempoBPM: Double
        switch mood {
        case .cheerful:
            chords = [[60, 64, 67, 72], [65, 69, 72, 77], [67, 71, 74, 79], [60, 64, 67, 76]]
            tempoBPM = 114
        case .cute:
            chords = [[62, 66, 69, 74], [67, 71, 74, 79], [69, 73, 76, 81], [62, 66, 69, 78]]
            tempoBPM = 120
        case .epic:
            chords = [[57, 60, 64, 69], [53, 57, 60, 65], [60, 64, 67, 72], [55, 59, 62, 67]]
            tempoBPM = 98
        case .cozy:
            chords = [[60, 64, 67, 71], [57, 60, 64, 67], [53, 57, 60, 64], [55, 59, 62, 67]]
            tempoBPM = 86
        case .mystery:
            chords = [[57, 60, 64, 71], [56, 59, 64, 68], [53, 57, 60, 64], [52, 56, 59, 64]]
            tempoBPM = 92
        }

        let beatDuration = 60.0 / tempoBPM
        let barDuration = beatDuration * 4.0

        var pcm = Data(capacity: frameCount * 2)
        for i in 0..<frameCount {
            let t = Double(i) / Double(sampleRate)
            let barIndex = Int(t / barDuration) % chords.count
            let chord = chords[barIndex]

            // Soft pad (fundamental + gentle fifth)
            var sample: Double = 0.0
            for note in chord.prefix(3) {
                let freq = 440.0 * pow(2.0, (note - 69.0) / 12.0)
                sample += sin(2.0 * .pi * freq * t) * 0.14
            }

            // Plucky cartoon marimba arpeggio on eighth notes
            let stepTime = beatDuration / 2.0
            let stepIndex = Int(t / stepTime)
            let stepLocalT = t - Double(stepIndex) * stepTime
            let arpNote = chord[stepIndex % chord.count] + 12.0
            let arpFreq = 440.0 * pow(2.0, (arpNote - 69.0) / 12.0)
            let env = exp(-stepLocalT * 9.5)
            sample += (sin(2.0 * .pi * arpFreq * t) + 0.35 * sin(4.0 * .pi * arpFreq * t)) * env * 0.22

            // Warm bass pulse on beat 1 and 3
            let bassLocalT = t.truncatingRemainder(dividingBy: beatDuration * 2.0)
            let bassNote = chord[0] - 12.0
            let bassFreq = 440.0 * pow(2.0, (bassNote - 69.0) / 12.0)
            let bassEnv = exp(-bassLocalT * 3.2)
            sample += sin(2.0 * .pi * bassFreq * t) * bassEnv * 0.20

            // Smooth fade in & fade out
            let fadeIn = min(1.0, t / 0.8)
            let fadeOut = min(1.0, max(0.0, (totalSeconds - t) / 1.2))
            let scaled = max(-0.92, min(0.92, sample * fadeIn * fadeOut))
            var intSample = Int16(scaled * Double(Int16.max)).littleEndian
            Swift.withUnsafeBytes(of: &intSample) { pcm.append(contentsOf: $0) }
        }

        let wav = GeminiService.wrapPCMAsWAV(
            pcmData: pcm,
            sampleRate: UInt32(sampleRate),
            channels: 1,
            bitsPerSample: 16
        )

        let url = AnimebotStorage.assetURL(for: "bgm_\(mood.rawValue)_\(UUID().uuidString).wav")
        do {
            try wav.write(to: url)
            return url
        } catch {
            return nil
        }
    }
}
