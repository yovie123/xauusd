import Foundation
import SwiftUI
import UIKit
import PhotosUI

// MARK: - Main Bot & Studio ViewModel

@MainActor
final class BotViewModel: ObservableObject {
    // Navigation & Settings
    @Published var selectedTab: Int = 0
    @Published var settings: AnimebotSettings
    @Published var geminiAPIKey: String
    @Published var pixabayAPIKey: String

    // Bot Chat & Composer
    @Published var messages: [BotChatMessage] = []
    @Published var promptText: String = ""
    @Published var contentMode: ContentMode = .storyCartoon
    @Published var selectedStyle: CartoonStyle3D = .pixar3D
    @Published var selectedAspectRatio: AspectRatioMode = .vertical9x16
    @Published var sceneCount: Int = 4
    @Published var autoRenderAfterAssets: Bool = true
    @Published var pendingAudioFileName: String?
    @Published var pendingAudioDisplayName: String?

    // Active Project & History
    @Published var currentProject: VideoProject?
    @Published var savedProjects: [VideoProject] = []

    // Pipeline & Alerts
    @Published var pipelinePhase: PipelinePhase = .idle
    @Published var toastMessage: String?

    // AI Idea Brainstormer
    @Published var showIdeaSheet: Bool = false
    @Published var selectedIdeaCategory: IdeaCategory = .viralTrending
    @Published var ideaTopicHint: String = ""
    @Published var generatedIdeas: [AIVideoIdea] = []
    @Published var isGeneratingIdeas: Bool = false

    var l10n: L10n { L10n(lang: settings.uiLanguage) }
    var hasGeminiKey: Bool { !geminiAPIKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    init() {
        let loadedSettings = AnimebotSettings.load()
        self.settings = loadedSettings
        self.geminiAPIKey = KeychainStore.shared.load(forKey: KeychainStore.geminiKeyName)
        self.pixabayAPIKey = KeychainStore.shared.load(forKey: KeychainStore.pixabayKeyName)
        self.loadProjects()

        let welcome = L10n(lang: loadedSettings.uiLanguage).welcomeMessage
        self.messages = [BotChatMessage(isUser: false, text: welcome)]
    }

    // MARK: - Settings Persistence

    func saveSettings() {
        settings.save()
    }

    func saveAPIKeys() {
        KeychainStore.shared.save(geminiAPIKey, forKey: KeychainStore.geminiKeyName)
        KeychainStore.shared.save(pixabayAPIKey, forKey: KeychainStore.pixabayKeyName)
        showToast(l10n.keysSavedNotice)
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task {
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            if self.toastMessage == message {
                self.toastMessage = nil
            }
        }
    }

    // MARK: - AI Video Idea Brainstormer (Gemini Suggests 5 Viral 3D Ideas)

    func openIdeaBrainstormer() {
        guard hasGeminiKey else {
            selectedTab = 3
            showToast(l10n.missingKeyBanner)
            return
        }
        showIdeaSheet = true
        if generatedIdeas.isEmpty && !isGeneratingIdeas {
            fetchAIIdeas()
        }
    }

    func fetchAIIdeas() {
        guard hasGeminiKey else {
            showIdeaSheet = false
            selectedTab = 3
            showToast(l10n.missingKeyBanner)
            return
        }
        guard !isGeneratingIdeas else { return }

        isGeneratingIdeas = true
        Task {
            do {
                let ideas = try await GeminiService.shared.generateVideoIdeas(
                    category: selectedIdeaCategory,
                    topicHint: ideaTopicHint,
                    language: settings.videoLanguage,
                    model: settings.geminiModel,
                    apiKey: geminiAPIKey
                )
                self.generatedIdeas = ideas
            } catch {
                self.showToast(error.localizedDescription)
            }
            self.isGeneratingIdeas = false
        }
    }

    func applyAIIdea(_ idea: AIVideoIdea, runImmediately: Bool) {
        selectedStyle = idea.suggestedStyle
        promptText = idea.fullPrompt
        showIdeaSheet = false

        if runImmediately {
            submitBotCommand()
        } else {
            showToast("Ide dipilih! Kamu bisa edit dulu atau klik Kirim.")
        }
    }

    func importSongAudio(from result: Result<[URL], Error>, applyToCurrentProject: Bool) {
        switch result {
        case .failure(let error):
            showToast("Gagal memilih lagu: \(error.localizedDescription)")
        case .success(let urls):
            guard let sourceURL = urls.first else { return }
            let accessed = sourceURL.startAccessingSecurityScopedResource()
            defer {
                if accessed { sourceURL.stopAccessingSecurityScopedResource() }
            }

            let ext = sourceURL.pathExtension.isEmpty ? "m4a" : sourceURL.pathExtension
            let savedName = "song_\(UUID().uuidString).\(ext)"
            let destURL = AnimebotStorage.assetURL(for: savedName)

            do {
                if FileManager.default.fileExists(atPath: destURL.path) {
                    try FileManager.default.removeItem(at: destURL)
                }
                try FileManager.default.copyItem(at: sourceURL, to: destURL)
                let label = sourceURL.lastPathComponent

                if applyToCurrentProject, var project = currentProject {
                    project.customAudioFileName = savedName
                    project.customAudioDisplayName = label
                    project.isMusicVideoMode = true
                    currentProject = project
                    upsertProject(project)
                } else {
                    pendingAudioFileName = savedName
                    pendingAudioDisplayName = label
                    contentMode = .songMusicVideo
                }
                showToast("Lagu siap dipakai: \(label)")
            } catch {
                showToast("Gagal menyalin audio: \(error.localizedDescription)")
            }
        }
    }

    func clearPendingSong() {
        pendingAudioFileName = nil
        pendingAudioDisplayName = nil
    }

    func toggleCurrentProjectMVMode(_ isMV: Bool) {
        guard var project = currentProject else { return }
        project.isMusicVideoMode = isMV
        currentProject = project
        upsertProject(project)
    }

    // MARK: - Full Autonomous Bot Pipeline

    func submitBotCommand() {
        let trimmed = promptText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !pipelinePhase.isRunning else { return }

        guard hasGeminiKey else {
            selectedTab = 3
            showToast(l10n.missingKeyBanner)
            return
        }

        messages.append(BotChatMessage(isUser: true, text: trimmed))
        promptText = ""

        Task {
            await runFullPipeline(userPrompt: trimmed)
        }
    }

    private func runFullPipeline(userPrompt: String) async {
        do {
            // 1. Gemini plans storyboard + character consistency sheet + search keywords
            pipelinePhase = .planningStoryboard
            let storyboard = try await GeminiService.shared.generateStoryboard(
                userPrompt: userPrompt,
                language: settings.videoLanguage,
                style: selectedStyle,
                aspectRatio: selectedAspectRatio,
                sceneCount: sceneCount,
                contentMode: contentMode,
                model: settings.geminiModel,
                apiKey: geminiAPIKey
            )

            let mood = MusicMood(rawValue: storyboard.musicMood.lowercased()) ?? .cheerful
            let initialScenes: [StoryScene] = storyboard.scenes.enumerated().map { idx, item in
                StoryScene(
                    index: idx,
                    title: item.title,
                    narration: item.narration,
                    visualPrompt3D: item.visualPrompt3D,
                    stockKeywords: item.stockKeywords,
                    cameraMotion: CameraMotion(rawValue: item.cameraMotion.lowercased()) ?? CameraMotion.allCases[idx % CameraMotion.allCases.count],
                    durationSeconds: 5.0
                )
            }

            var project = VideoProject(
                title: storyboard.title,
                userPrompt: userPrompt,
                language: settings.videoLanguage,
                style: selectedStyle,
                aspectRatio: selectedAspectRatio,
                musicMood: mood,
                characterSheet: storyboard.characterSheet,
                scenes: initialScenes,
                customAudioFileName: pendingAudioFileName,
                customAudioDisplayName: pendingAudioDisplayName,
                isMusicVideoMode: contentMode == .songMusicVideo && pendingAudioFileName != nil
            )

            currentProject = project
            upsertProject(project)

            let planMsg: String
            switch settings.uiLanguage {
            case .indonesian:
                planMsg = "Storyboard siap: \"\(project.title)\" (\(project.scenes.count) adegan 3D). Sekarang saya cari & buat bahan 3D + suara otomatis..."
            case .english:
                planMsg = "Storyboard ready: \"\(project.title)\" (\(project.scenes.count) 3D scenes). Now sourcing & generating 3D visuals + dubbing..."
            case .korean:
                planMsg = "스토리보드 완성: \"\(project.title)\" (3D 장면 \(project.scenes.count)개). 이제 3D 소재와 음성을 자동 생성합니다..."
            }
            messages.append(BotChatMessage(isUser: false, text: planMsg, linkedProjectID: project.id))

            // 2. Autonomously source/generate 3D images for each scene
            let total = project.scenes.count
            for idx in 0..<total {
                pipelinePhase = .sourcingAssets(current: idx + 1, total: total)
                let sourced = await AssetSourcingService.shared.sourceVisual(
                    for: project.scenes[idx],
                    characterSheet: project.characterSheet,
                    style: project.style,
                    aspectRatio: project.aspectRatio,
                    mode: settings.assetSourceMode,
                    geminiAPIKey: geminiAPIKey,
                    pixabayAPIKey: pixabayAPIKey
                )
                project.scenes[idx].imageFileName = sourced.fileName
                project.scenes[idx].assetSourceTag = sourced.sourceTag
                currentProject = project
                upsertProject(project)
            }

            // 3. Synthesize multilingual voiceover (ID / EN / KO) unless pure imported Song MV mode
            if project.isMusicVideoMode && project.customAudioFileName != nil {
                for idx in 0..<total {
                    project.scenes[idx].durationSeconds = 5.0
                }
                currentProject = project
                upsertProject(project)
            } else {
                for idx in 0..<total {
                    pipelinePhase = .generatingVoices(current: idx + 1, total: total)
                    if let voice = await SpeechService.shared.synthesizeVoice(
                        text: project.scenes[idx].narration,
                        language: project.language,
                        mode: settings.voiceEngineMode,
                        geminiAPIKey: geminiAPIKey
                    ) {
                        project.scenes[idx].audioFileName = voice.fileName
                        project.scenes[idx].durationSeconds = max(3.5, voice.durationSeconds)
                    } else {
                        project.scenes[idx].durationSeconds = max(4.0, Double(project.scenes[idx].narration.count) / 14.0)
                    }
                    currentProject = project
                    upsertProject(project)
                }
            }

            // 4. Render final 3D video on iPhone if Auto Render is ON
            if autoRenderAfterAssets {
                try await renderCurrentProjectInternal()
            } else {
                pipelinePhase = .completed
                selectedTab = 1
                let readyMsg: String
                switch settings.uiLanguage {
                case .indonesian:
                    readyMsg = "Semua bahan 3D siap di tab Studio 3D! Kamu bisa edit teks, ganti gambar dari Gemini Pro, lalu klik Render Video."
                case .english:
                    readyMsg = "All 3D assets are ready in 3D Studio! Edit scripts or import Gemini Pro images, then tap Render Video."
                case .korean:
                    readyMsg = "3D 스튜디오에 모든 소재가 준비되었습니다! 편집하거나 Gemini Pro 이미지를 불러온 뒤 렌더링하세요."
                }
                messages.append(BotChatMessage(isUser: false, text: readyMsg, linkedProjectID: project.id))
            }
        } catch {
            pipelinePhase = .failed(error.localizedDescription)
            messages.append(BotChatMessage(isUser: false, text: "Error: \(error.localizedDescription)"))
        }
    }

    // MARK: - Render Active Project (From Studio or Auto Pipeline)

    func renderCurrentProject() {
        guard currentProject != nil, !pipelinePhase.isRunning else { return }
        Task {
            do {
                try await renderCurrentProjectInternal()
            } catch {
                pipelinePhase = .failed(error.localizedDescription)
                showToast(error.localizedDescription)
            }
        }
    }

    private func renderCurrentProjectInternal() async throws {
        guard var project = currentProject else { return }

        // Ensure any edited scene without voice gets fresh voiceover (unless pure imported song MV)
        if !(project.isMusicVideoMode && project.customAudioFileName != nil) {
            let total = project.scenes.count
            for idx in 0..<total {
                if project.scenes[idx].audioFileName == nil {
                    pipelinePhase = .generatingVoices(current: idx + 1, total: total)
                    if let voice = await SpeechService.shared.synthesizeVoice(
                        text: project.scenes[idx].narration,
                        language: project.language,
                        mode: settings.voiceEngineMode,
                        geminiAPIKey: geminiAPIKey
                    ) {
                        project.scenes[idx].audioFileName = voice.fileName
                        project.scenes[idx].durationSeconds = max(3.5, voice.durationSeconds)
                    }
                }
            }
        }

        pipelinePhase = .composingMusic
        pipelinePhase = .renderingVideo(progress: 0.02)

        let renderedFile = try await VideoRenderer.shared.renderProject(
            project,
            enableSubtitles: settings.enableSubtitles,
            enableBGM: settings.enableBGM,
            enableWatermark: settings.enableWatermark
        ) { [weak self] progress in
            Task { @MainActor in
                self?.pipelinePhase = .renderingVideo(progress: progress)
            }
        }

        project.renderedVideoFileName = renderedFile
        currentProject = project
        upsertProject(project)
        pipelinePhase = .completed

        let doneMsg: String
        switch settings.uiLanguage {
        case .indonesian:
            doneMsg = "Video kartun 3D \"\(project.title)\" selesai dirender di iPhone! Ketuk untuk putar atau simpan ke Galeri."
        case .english:
            doneMsg = "3D cartoon video \"\(project.title)\" finished rendering on your iPhone! Tap to watch or save to Photos."
        case .korean:
            doneMsg = "3D 만화 영상 \"\(project.title)\" 렌더링 완료! 탭하여 재생하거나 사진첩에 저장하세요."
        }
        messages.append(BotChatMessage(isUser: false, text: doneMsg, linkedProjectID: project.id))
        showToast(l10n.pipelineStatus(.completed))
    }

    // MARK: - Studio Controls (Gemini Pro Import, Single-Scene Regenerate, Edit)

    func regenerateSceneImage(sceneID: UUID) {
        guard var project = currentProject,
              let idx = project.scenes.firstIndex(where: { $0.id == sceneID }) else { return }

        project.scenes[idx].isGeneratingAsset = true
        currentProject = project

        Task {
            let sourced = await AssetSourcingService.shared.sourceVisual(
                for: project.scenes[idx],
                characterSheet: project.characterSheet,
                style: project.style,
                aspectRatio: project.aspectRatio,
                mode: settings.assetSourceMode,
                geminiAPIKey: geminiAPIKey,
                pixabayAPIKey: pixabayAPIKey
            )
            guard var updated = self.currentProject,
                  let foundIdx = updated.scenes.firstIndex(where: { $0.id == sceneID }) else { return }
            updated.scenes[foundIdx].imageFileName = sourced.fileName
            updated.scenes[foundIdx].importedVideoFileName = nil
            updated.scenes[foundIdx].assetSourceTag = sourced.sourceTag
            updated.scenes[foundIdx].isGeneratingAsset = false
            self.currentProject = updated
            self.upsertProject(updated)
        }
    }

    func updateSceneNarration(sceneID: UUID, newNarration: String) {
        guard var project = currentProject,
              let idx = project.scenes.firstIndex(where: { $0.id == sceneID }) else { return }
        if project.scenes[idx].narration != newNarration {
            project.scenes[idx].narration = newNarration
            project.scenes[idx].audioFileName = nil // Re-synthesize voice on next render
            currentProject = project
            upsertProject(project)
        }
    }

    func updateSceneMotion(sceneID: UUID, motion: CameraMotion) {
        guard var project = currentProject,
              let idx = project.scenes.firstIndex(where: { $0.id == sceneID }) else { return }
        project.scenes[idx].cameraMotion = motion
        currentProject = project
        upsertProject(project)
    }

    func copyGeminiProPrompt(for scene: StoryScene) {
        guard let project = currentProject else { return }
        let full = """
        [3D Cartoon Frame — \(project.style.title) — \(project.aspectRatio.rawValue)]
        Character Reference: \(project.characterSheet)
        Scene Action: \(scene.visualPrompt3D)
        Style Details: \(project.style.promptDescriptor), \(project.aspectRatio.promptHint), no text, no watermark.
        """
        UIPasteboard.general.string = full
        switch settings.uiLanguage {
        case .indonesian: showToast("Prompt 3D disalin! Tempel di app Gemini Pro lalu import hasilnya.")
        case .english: showToast("3D prompt copied! Paste in Gemini Pro app, then import the result.")
        case .korean: showToast("3D 프롬프트 복사됨! Gemini Pro 앱에 붙여넣고 결과를 불러오세요.")
        }
    }

    func importPickedMedia(item: PhotosPickerItem, for sceneID: UUID) {
        Task {
            // Try loading as Movie first (for Gemini Pro Veo clips), else Image
            if let movieData = try? await item.loadTransferable(type: Data.self) {
                if let uiImage = UIImage(data: movieData),
                   let savedImg = AssetSourcingService.shared.saveImageData(movieData) {
                    _ = uiImage
                    applyImportedImage(fileName: savedImg, sceneID: sceneID)
                    return
                }
                // Treat as video data if not decodable as UIImage
                let vidName = "imported_\(UUID().uuidString).mp4"
                let dest = AnimebotStorage.assetURL(for: vidName)
                do {
                    try movieData.write(to: dest)
                    applyImportedVideo(fileName: vidName, sceneID: sceneID)
                } catch {
                    showToast("Import gagal: \(error.localizedDescription)")
                }
            }
        }
    }

    private func applyImportedImage(fileName: String, sceneID: UUID) {
        guard var project = currentProject,
              let idx = project.scenes.firstIndex(where: { $0.id == sceneID }) else { return }
        project.scenes[idx].imageFileName = fileName
        project.scenes[idx].importedVideoFileName = nil
        project.scenes[idx].assetSourceTag = "Gemini Pro / Photos"
        currentProject = project
        upsertProject(project)
        showToast("Gambar 3D berhasil di-import!")
    }

    private func applyImportedVideo(fileName: String, sceneID: UUID) {
        guard var project = currentProject,
              let idx = project.scenes.firstIndex(where: { $0.id == sceneID }) else { return }
        project.scenes[idx].importedVideoFileName = fileName
        project.scenes[idx].assetSourceTag = "Video Clip"
        currentProject = project
        upsertProject(project)
        showToast("Klip video berhasil di-import!")
    }

    // MARK: - Save & Delete Projects

    func saveVideoToIPhonePhotos(project: VideoProject) {
        guard let fileName = project.renderedVideoFileName else { return }
        let url = AnimebotStorage.videoURL(for: fileName)
        Task {
            do {
                try await VideoRenderer.shared.saveToPhotos(videoURL: url)
                showToast(l10n.savedSuccess)
            } catch {
                showToast(error.localizedDescription)
            }
        }
    }

    func openProjectInStudio(_ projectID: UUID) {
        if let found = savedProjects.first(where: { $0.id == projectID }) {
            currentProject = found
            selectedTab = 1
        }
    }

    func deleteProject(_ project: VideoProject) {
        savedProjects.removeAll { $0.id == project.id }
        if currentProject?.id == project.id {
            currentProject = savedProjects.first
        }
        if let video = project.renderedVideoFileName {
            try? FileManager.default.removeItem(at: AnimebotStorage.videoURL(for: video))
        }
        for scene in project.scenes {
            if let img = scene.imageFileName { try? FileManager.default.removeItem(at: AnimebotStorage.assetURL(for: img)) }
            if let vid = scene.importedVideoFileName { try? FileManager.default.removeItem(at: AnimebotStorage.assetURL(for: vid)) }
            if let aud = scene.audioFileName { try? FileManager.default.removeItem(at: AnimebotStorage.assetURL(for: aud)) }
        }
        persistProjects()
    }

    private func upsertProject(_ project: VideoProject) {
        if let idx = savedProjects.firstIndex(where: { $0.id == project.id }) {
            savedProjects[idx] = project
        } else {
            savedProjects.insert(project, at: 0)
        }
        persistProjects()
    }

    private func loadProjects() {
        guard let data = try? Data(contentsOf: AnimebotStorage.projectsIndexURL),
              let decoded = try? JSONDecoder().decode([VideoProject].self, from: data) else {
            return
        }
        savedProjects = decoded
        currentProject = decoded.first
    }

    private func persistProjects() {
        if let data = try? JSONEncoder().encode(savedProjects) {
            try? data.write(to: AnimebotStorage.projectsIndexURL)
        }
    }
}
