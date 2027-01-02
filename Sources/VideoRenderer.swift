import Foundation
import AVFoundation
import CoreMedia
import CoreVideo
import UIKit
import Photos

// MARK: - On-Device 3D Cartoon Video Renderer (AVAssetWriter + AVFoundation Audio Mix)

enum VideoRendererError: LocalizedError {
    case noScenes
    case writerInitFailed(String)
    case pixelBufferFailed
    case exportFailed(String)
    case photoPermissionDenied

    var errorDescription: String? {
        switch self {
        case .noScenes: return "Tidak ada adegan untuk dirender."
        case .writerInitFailed(let msg): return "Gagal memulai video encoder: \(msg)"
        case .pixelBufferFailed: return "Gagal membuat frame buffer."
        case .exportFailed(let msg): return "Gagal menggabungkan audio & video: \(msg)"
        case .photoPermissionDenied: return "Izin akses Galeri Foto ditolak. Aktifkan di Pengaturan iPhone."
        }
    }
}

final class VideoRenderer {
    static let shared = VideoRenderer()
    private init() {}

    private struct PreparedScene {
        let scene: StoryScene
        let startTime: Double
        let duration: Double
        let image: UIImage?
        let videoGenerator: AVAssetImageGenerator?
        let videoDuration: Double
        let subtitleChunks: [String]
    }

    func renderProject(
        _ project: VideoProject,
        enableSubtitles: Bool,
        enableBGM: Bool,
        enableWatermark: Bool,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> String {
        guard !project.scenes.isEmpty else { throw VideoRendererError.noScenes }

        let renderSize = project.aspectRatio.renderSize
        let fps: Int32 = 30
        let transitionDuration = 0.35

        // 1. Prepare scene timeline & visual loaders
        var prepared: [PreparedScene] = []
        var cursor: Double = 0.0

        for scene in project.scenes {
            let safeDuration = max(3.0, scene.durationSeconds + 0.55)
            var loadedImage: UIImage? = nil
            var generator: AVAssetImageGenerator? = nil
            var clipDur: Double = 0

            if let videoName = scene.importedVideoFileName {
                let vidURL = AnimebotStorage.assetURL(for: videoName)
                if FileManager.default.fileExists(atPath: vidURL.path) {
                    let asset = AVURLAsset(url: vidURL)
                    let gen = AVAssetImageGenerator(asset: asset)
                    gen.appliesPreferredTrackTransform = true
                    gen.requestedTimeToleranceBefore = CMTime(seconds: 0.05, preferredTimescale: 600)
                    gen.requestedTimeToleranceAfter = CMTime(seconds: 0.05, preferredTimescale: 600)
                    gen.maximumSize = CGSize(width: renderSize.width * 1.2, height: renderSize.height * 1.2)
                    generator = gen
                    if let d = try? await asset.load(.duration) {
                        let s = CMTimeGetSeconds(d)
                        clipDur = (s.isFinite && s > 0.2) ? s : safeDuration
                    }
                }
            }

            if generator == nil, let imgName = scene.imageFileName {
                let imgURL = AnimebotStorage.assetURL(for: imgName)
                loadedImage = UIImage(contentsOfFile: imgURL.path)
            }

            let chunks = Self.splitSubtitleIntoChunks(scene.narration)
            prepared.append(
                PreparedScene(
                    scene: scene,
                    startTime: cursor,
                    duration: safeDuration,
                    image: loadedImage,
                    videoGenerator: generator,
                    videoDuration: clipDur,
                    subtitleChunks: chunks
                )
            )
            cursor += safeDuration
        }

        let totalDuration = cursor
        let tempVideoURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("animebot_silent_\(UUID().uuidString).mp4")

        // 2. Render video frames (0% -> 80% progress)
        try await renderSilentVisualTrack(
            scenes: prepared,
            totalDuration: totalDuration,
            size: renderSize,
            fps: fps,
            transitionDuration: transitionDuration,
            enableSubtitles: enableSubtitles,
            enableWatermark: enableWatermark,
            outputURL: tempVideoURL
        ) { visualProgress in
            onProgress(visualProgress * 0.80)
        }

        // 3. Determine music track: imported song file (MP3/M4A/WAV) OR synthesized cartoon BGM
        var bgmURL: URL? = nil
        var shouldDeleteBGM = false
        var playSongAtFullVolume = false

        if let customAudio = project.customAudioFileName {
            let customURL = AnimebotStorage.assetURL(for: customAudio)
            if FileManager.default.fileExists(atPath: customURL.path) {
                bgmURL = customURL
                shouldDeleteBGM = false
                playSongAtFullVolume = project.isMusicVideoMode
            }
        }

        if bgmURL == nil && enableBGM {
            bgmURL = AssetSourcingService.shared.synthesizeCartoonBGM(
                mood: project.musicMood,
                durationSeconds: totalDuration
            )
            shouldDeleteBGM = true
        }
        onProgress(0.86)

        // 4. Mux rendered visual track + per-scene dubbing + music track -> Final MP4
        let finalFileName = "Animebot_\(project.id.uuidString.prefix(8))_\(Int(Date().timeIntervalSince1970)).mp4"
        let finalURL = AnimebotStorage.videoURL(for: finalFileName)

        try await muxVideoAndAudio(
            silentVideoURL: tempVideoURL,
            scenes: prepared,
            bgmURL: bgmURL,
            includeVoiceTrack: !playSongAtFullVolume,
            bgmVolume: playSongAtFullVolume ? 1.0 : 0.20,
            totalDuration: totalDuration,
            outputURL: finalURL
        )

        // Cleanup temporary files
        try? FileManager.default.removeItem(at: tempVideoURL)
        if shouldDeleteBGM, let bgmURL = bgmURL {
            try? FileManager.default.removeItem(at: bgmURL)
        }

        onProgress(1.0)
        return finalFileName
    }

    // MARK: - Stage 1: Frame-by-Frame Hardware H.264 Visual Renderer

    private func renderSilentVisualTrack(
        scenes: [PreparedScene],
        totalDuration: Double,
        size: CGSize,
        fps: Int32,
        transitionDuration: Double,
        enableSubtitles: Bool,
        enableWatermark: Bool,
        outputURL: URL,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws {
        try await Task.detached(priority: .userInitiated) {
            try? FileManager.default.removeItem(at: outputURL)

            let writer: AVAssetWriter
            do {
                writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
            } catch {
                throw VideoRendererError.writerInitFailed(error.localizedDescription)
            }

            let videoSettings: [String: Any] = [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: Int(size.width),
                AVVideoHeightKey: Int(size.height),
                AVVideoCompressionPropertiesKey: [
                    AVVideoAverageBitRateKey: 5_500_000,
                    AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                    AVVideoMaxKeyFrameIntervalKey: Int(fps)
                ]
            ]

            let writerInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
            writerInput.expectsMediaDataInRealTime = false

            let attrs: [String: Any] = [
                kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32ARGB),
                kCVPixelBufferWidthKey as String: Int(size.width),
                kCVPixelBufferHeightKey as String: Int(size.height),
                kCVPixelBufferCGImageCompatibilityKey as String: true,
                kCVPixelBufferCGBitmapContextCompatibilityKey as String: true
            ]

            let adaptor = AVAssetWriterInputPixelBufferAdaptor(
                assetWriterInput: writerInput,
                sourcePixelBufferAttributes: attrs
            )

            guard writer.canAdd(writerInput) else {
                throw VideoRendererError.writerInitFailed("Cannot attach video input")
            }
            writer.add(writerInput)

            guard writer.startWriting() else {
                throw VideoRendererError.writerInitFailed(writer.error?.localizedDescription ?? "startWriting failed")
            }
            writer.startSession(atSourceTime: .zero)

            let totalFrames = max(1, Int((totalDuration * Double(fps)).rounded()))
            let colorSpace = CGColorSpaceCreateDeviceRGB()

            for frameIndex in 0..<totalFrames {
                while !writerInput.isReadyForMoreMediaData {
                    Thread.sleep(forTimeInterval: 0.004)
                }

                let t = Double(frameIndex) / Double(fps)
                let presentationTime = CMTime(value: CMTimeValue(frameIndex), timescale: fps)

                guard let pool = adaptor.pixelBufferPool else {
                    throw VideoRendererError.pixelBufferFailed
                }

                var pixelBufferOut: CVPixelBuffer?
                let status = CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &pixelBufferOut)
                guard status == kCVReturnSuccess, let pixelBuffer = pixelBufferOut else {
                    throw VideoRendererError.pixelBufferFailed
                }

                autoreleasepool {
                    CVPixelBufferLockBaseAddress(pixelBuffer, [])
                    defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, []) }

                    if let baseAddress = CVPixelBufferGetBaseAddress(pixelBuffer),
                       let context = CGContext(
                        data: baseAddress,
                        width: Int(size.width),
                        height: Int(size.height),
                        bitsPerComponent: 8,
                        bytesPerRow: CVPixelBufferGetBytesPerRow(pixelBuffer),
                        space: colorSpace,
                        bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
                       ) {
                        Self.drawFrame(
                            in: context,
                            size: size,
                            time: t,
                            scenes: scenes,
                            transitionDuration: transitionDuration,
                            enableSubtitles: enableSubtitles,
                            enableWatermark: enableWatermark
                        )
                    }
                }

                if !adaptor.append(pixelBuffer, withPresentationTime: presentationTime) {
                    throw VideoRendererError.writerInitFailed(writer.error?.localizedDescription ?? "append frame failed")
                }

                if frameIndex % 10 == 0 || frameIndex == totalFrames - 1 {
                    onProgress(Double(frameIndex + 1) / Double(totalFrames))
                }
            }

            writerInput.markAsFinished()
            await withCheckedContinuation { continuation in
                writer.finishWriting {
                    continuation.resume()
                }
            }

            if writer.status != .completed {
                throw VideoRendererError.writerInitFailed(writer.error?.localizedDescription ?? "Writer did not complete")
            }
        }.value
    }

    // MARK: - CoreGraphics + UIKit Frame Compositor

    private static func drawFrame(
        in context: CGContext,
        size: CGSize,
        time: Double,
        scenes: [PreparedScene],
        transitionDuration: Double,
        enableSubtitles: Bool,
        enableWatermark: Bool
    ) {
        // Flip into UIKit top-left origin coordinate space so images and text render upright
        context.saveGState()
        context.translateBy(x: 0, y: size.height)
        context.scaleBy(x: 1.0, y: -1.0)
        UIGraphicsPushContext(context)
        defer {
            UIGraphicsPopContext()
            context.restoreGState()
        }

        // Fill dark studio background
        UIColor(red: 0.05, green: 0.05, blue: 0.10, alpha: 1.0).setFill()
        UIRectFill(CGRect(origin: .zero, size: size))

        // Locate active scene index
        var activeIdx = scenes.count - 1
        for i in 0..<scenes.count {
            let s = scenes[i]
            if time >= s.startTime && time < (s.startTime + s.duration) {
                activeIdx = i
                break
            }
        }

        let current = scenes[activeIdx]
        let localTime = max(0, time - current.startTime)
        let normProgress = min(1.0, localTime / max(0.01, current.duration))

        // Draw primary scene with smooth 3D Ken Burns motion
        drawSceneVisual(
            current,
            localTime: localTime,
            progress: normProgress,
            size: size,
            alpha: 1.0
        )

        // Smooth cross-dissolve into next scene during tail window
        let timeRemaining = (current.startTime + current.duration) - time
        if activeIdx + 1 < scenes.count && timeRemaining < transitionDuration && timeRemaining > 0 {
            let nextScene = scenes[activeIdx + 1]
            let fadeAlpha = CGFloat(1.0 - (timeRemaining / transitionDuration))
            drawSceneVisual(
                nextScene,
                localTime: 0,
                progress: 0,
                size: size,
                alpha: max(0, min(1, fadeAlpha))
            )
        }

        // Subtle cinematic bottom vignette for readable captions
        drawBottomVignette(in: context, size: size)

        // Draw TikTok/Reels-style subtitles
        if enableSubtitles && !current.subtitleChunks.isEmpty {
            let chunkCount = current.subtitleChunks.count
            let chunkIdx = min(chunkCount - 1, Int(normProgress * Double(chunkCount)))
            let caption = current.subtitleChunks[chunkIdx]
            drawSubtitle(caption, in: size)
        }

        // Subtle watermark if enabled
        if enableWatermark {
            drawWatermark(in: size)
        }
    }

    private static func drawSceneVisual(
        _ prepared: PreparedScene,
        localTime: Double,
        progress: Double,
        size: CGSize,
        alpha: CGFloat
    ) {
        var frameImage: UIImage? = prepared.image
        if let gen = prepared.videoGenerator {
            let sampleSec = prepared.videoDuration > 0.2 ? localTime.truncatingRemainder(dividingBy: prepared.videoDuration) : localTime
            let cmTime = CMTime(seconds: max(0, sampleSec), preferredTimescale: 600)
            if let cgImg = try? gen.copyCGImage(at: cmTime, actualTime: nil) {
                frameImage = UIImage(cgImage: cgImg)
            }
        }

        guard let img = frameImage else { return }

        // Smoothstep easing for cinematic motion
        let eased = progress * progress * (3.0 - 2.0 * progress)

        let imgAspect = img.size.width / max(1, img.size.height)
        let canvasAspect = size.width / max(1, size.height)

        var baseW: CGFloat
        var baseH: CGFloat
        if imgAspect > canvasAspect {
            baseH = size.height
            baseW = baseH * imgAspect
        } else {
            baseW = size.width
            baseH = baseW / imgAspect
        }

        var scale: CGFloat = 1.0
        var offsetX: CGFloat = 0
        var offsetY: CGFloat = 0

        switch prepared.scene.cameraMotion {
        case .zoomIn:
            scale = 1.02 + CGFloat(eased) * 0.14
        case .zoomOut:
            scale = 1.16 - CGFloat(eased) * 0.14
        case .panLeft:
            scale = 1.15
            offsetX = CGFloat(0.5 - eased) * size.width * 0.11
        case .panRight:
            scale = 1.15
            offsetX = CGFloat(eased - 0.5) * size.width * 0.11
        case .diagonalDrift:
            scale = 1.06 + CGFloat(eased) * 0.11
            offsetX = CGFloat(eased - 0.5) * size.width * 0.06
            offsetY = CGFloat(0.5 - eased) * size.height * 0.05
        }

        let drawW = baseW * scale
        let drawH = baseH * scale
        let drawX = (size.width - drawW) / 2.0 + offsetX
        let drawY = (size.height - drawH) / 2.0 + offsetY

        img.draw(in: CGRect(x: drawX, y: drawY, width: drawW, height: drawH), blendMode: .normal, alpha: alpha)
    }

    private static func drawBottomVignette(in context: CGContext, size: CGSize) {
        let colors = [
            UIColor.clear.cgColor,
            UIColor.black.withAlphaComponent(0.58).cgColor
        ] as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.0, 1.0]) {
            context.drawLinearGradient(
                gradient,
                start: CGPoint(x: 0, y: size.height * 0.62),
                end: CGPoint(x: 0, y: size.height),
                options: []
            )
        }
    }

    private static func drawSubtitle(_ text: String, in size: CGSize) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let fontSize: CGFloat = size.width >= 1000 ? 40 : 34
        let font = UIFont.systemFont(ofSize: fontSize, weight: .heavy)

        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineSpacing = 4

        let shadow = NSShadow()
        shadow.shadowColor = UIColor.black.withAlphaComponent(0.95)
        shadow.shadowBlurRadius = 6
        shadow.shadowOffset = CGSize(width: 0, height: 2)

        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor(red: 1.0, green: 0.96, blue: 0.72, alpha: 1.0),
            .paragraphStyle: paragraph,
            .strokeColor: UIColor.black,
            .strokeWidth: -3.0,
            .shadow: shadow
        ]

        let maxWidth = size.width - 72
        let attributed = NSAttributedString(string: trimmed, attributes: attrs)
        let bounds = attributed.boundingRect(
            with: CGSize(width: maxWidth, height: size.height * 0.32),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            context: nil
        )

        let padH: CGFloat = 22
        let padV: CGFloat = 14
        let pillW = min(size.width - 40, bounds.width + padH * 2)
        let pillH = bounds.height + padV * 2
        let pillX = (size.width - pillW) / 2.0
        let pillY = size.height - pillH - (size.height * 0.11)

        let pillRect = CGRect(x: pillX, y: pillY, width: pillW, height: pillH)
        let pillPath = UIBezierPath(roundedRect: pillRect, cornerRadius: 18)
        UIColor.black.withAlphaComponent(0.55).setFill()
        pillPath.fill()

        let textRect = CGRect(
            x: pillX + padH,
            y: pillY + padV,
            width: pillW - padH * 2,
            height: bounds.height + 4
        )
        attributed.draw(with: textRect, options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
    }

    private static func drawWatermark(in size: CGSize) {
        let label = "Animebot 3D"
        let font = UIFont.systemFont(ofSize: 20, weight: .bold)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor.white.withAlphaComponent(0.85)
        ]
        let textSize = (label as NSString).size(withAttributes: attrs)
        let rect = CGRect(
            x: size.width - textSize.width - 40,
            y: 36,
            width: textSize.width + 20,
            height: textSize.height + 10
        )
        let path = UIBezierPath(roundedRect: rect, cornerRadius: 10)
        UIColor.black.withAlphaComponent(0.45).setFill()
        path.fill()
        (label as NSString).draw(at: CGPoint(x: rect.minX + 10, y: rect.minY + 5), withAttributes: attrs)
    }

    private static func splitSubtitleIntoChunks(_ text: String) -> [String] {
        let words = text
            .replacingOccurrences(of: "\n", with: " ")
            .split(separator: " ")
            .map(String.init)
        guard !words.isEmpty else { return [] }
        if words.count <= 9 {
            return [words.joined(separator: " ")]
        }
        let mid = (words.count + 1) / 2
        let first = words[0..<mid].joined(separator: " ")
        let second = words[mid..<words.count].joined(separator: " ")
        return [first, second]
    }

    // MARK: - Stage 2: Audio & Video Composition Muxer

    private func muxVideoAndAudio(
        silentVideoURL: URL,
        scenes: [PreparedScene],
        bgmURL: URL?,
        includeVoiceTrack: Bool,
        bgmVolume: Float,
        totalDuration: Double,
        outputURL: URL
    ) async throws {
        let composition = AVMutableComposition()
        let videoAsset = AVURLAsset(url: silentVideoURL)

        let videoTracks = try await videoAsset.loadTracks(withMediaType: .video)
        guard let sourceVideoTrack = videoTracks.first,
              let compVideoTrack = composition.addMutableTrack(
                withMediaType: .video,
                preferredTrackID: kCMPersistentTrackID_Invalid
              ) else {
            throw VideoRendererError.exportFailed("Silent video track missing")
        }

        let videoDuration = try await videoAsset.load(.duration)
        try compVideoTrack.insertTimeRange(
            CMTimeRange(start: .zero, duration: videoDuration),
            of: sourceVideoTrack,
            at: .zero
        )

        var audioMixParams: [AVMutableAudioMixInputParameters] = []

        // Add narration voice tracks at exact scene timestamps (skipped when pure MV song plays at full volume)
        if includeVoiceTrack, let voiceTrack = composition.addMutableTrack(
            withMediaType: .audio,
            preferredTrackID: kCMPersistentTrackID_Invalid
        ) {
            for prepared in scenes {
                guard let audioName = prepared.scene.audioFileName else { continue }
                let audioURL = AnimebotStorage.assetURL(for: audioName)
                guard FileManager.default.fileExists(atPath: audioURL.path) else { continue }

                let audioAsset = AVURLAsset(url: audioURL)
                if let srcTracks = try? await audioAsset.loadTracks(withMediaType: .audio),
                   let srcAudio = srcTracks.first,
                   let audioDur = try? await audioAsset.load(.duration) {
                    let maxAllowed = CMTime(seconds: prepared.duration, preferredTimescale: 600)
                    let clampedDur = CMTimeMinimum(audioDur, maxAllowed)
                    let insertAt = CMTime(seconds: prepared.startTime + 0.15, preferredTimescale: 600)
                    try? voiceTrack.insertTimeRange(
                        CMTimeRange(start: .zero, duration: clampedDur),
                        of: srcAudio,
                        at: insertAt
                    )
                }
            }
            let voiceParams = AVMutableAudioMixInputParameters(track: voiceTrack)
            voiceParams.setVolume(1.0, at: .zero)
            audioMixParams.append(voiceParams)
        }

        // Add ducked cartoon BGM track
        if let bgmURL = bgmURL,
           FileManager.default.fileExists(atPath: bgmURL.path),
           let bgmCompTrack = composition.addMutableTrack(
            withMediaType: .audio,
            preferredTrackID: kCMPersistentTrackID_Invalid
           ) {
            let bgmAsset = AVURLAsset(url: bgmURL)
            if let srcTracks = try? await bgmAsset.loadTracks(withMediaType: .audio),
               let srcBGM = srcTracks.first,
               let bgmDur = try? await bgmAsset.load(.duration) {
                let targetDur = CMTime(seconds: totalDuration, preferredTimescale: 600)
                let clampedDur = CMTimeMinimum(bgmDur, targetDur)
                try? bgmCompTrack.insertTimeRange(
                    CMTimeRange(start: .zero, duration: clampedDur),
                    of: srcBGM,
                    at: .zero
                )
                let bgmParams = AVMutableAudioMixInputParameters(track: bgmCompTrack)
                bgmParams.setVolume(bgmVolume, at: .zero)
                audioMixParams.append(bgmParams)
            }
        }

        try? FileManager.default.removeItem(at: outputURL)

        guard let exportSession = AVAssetExportSession(
            asset: composition,
            presetName: AVAssetExportPresetHighestQuality
        ) else {
            throw VideoRendererError.exportFailed("Failed to create export session")
        }

        exportSession.outputURL = outputURL
        exportSession.outputFileType = .mp4
        exportSession.shouldOptimizeForNetworkUse = true

        if !audioMixParams.isEmpty {
            let audioMix = AVMutableAudioMix()
            audioMix.inputParameters = audioMixParams
            exportSession.audioMix = audioMix
        }

        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            exportSession.exportAsynchronously {
                continuation.resume()
            }
        }

        if exportSession.status != .completed {
            throw VideoRendererError.exportFailed(exportSession.error?.localizedDescription ?? "Export status \(exportSession.status.rawValue)")
        }
    }

    // MARK: - Save Final Video Directly to iPhone Photos

    func saveToPhotos(videoURL: URL) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw VideoRendererError.photoPermissionDenied
        }

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: videoURL)
            }) { success, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else if success {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: VideoRendererError.exportFailed("Gagal menyimpan ke Galeri"))
                }
            }
        }
    }
}
