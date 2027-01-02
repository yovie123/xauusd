import SwiftUI
import UIKit
import PhotosUI
import AVKit
import UniformTypeIdentifiers

struct StoryboardStudioView: View {
    @EnvironmentObject var vm: BotViewModel
    @State private var showCharacterSheet: Bool = false
    @State private var showStudioSongImporter: Bool = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.05, green: 0.05, blue: 0.12).ignoresSafeArea()

                if let project = vm.currentProject {
                    ScrollView {
                        VStack(spacing: 16) {
                            projectHeaderCard(project)

                            if let renderedName = project.renderedVideoFileName {
                                renderedVideoSection(project: project, fileName: renderedName)
                            }

                            if vm.pipelinePhase.isRunning {
                                HStack(spacing: 10) {
                                    ProgressView().tint(.cyan)
                                    Text(vm.l10n.pipelineStatus(vm.pipelinePhase))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(.white)
                                    Spacer()
                                }
                                .padding(14)
                                .background(Color.cyan.opacity(0.14))
                                .cornerRadius(14)
                            }

                            // Character Consistency Reference
                            DisclosureGroup(isExpanded: $showCharacterSheet) {
                                Text(project.characterSheet)
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.85))
                                    .padding(.top, 6)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            } label: {
                                Label(vm.l10n.characterLockTitle, systemImage: "person.crop.rectangle.stack.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(.cyan)
                            }
                            .padding(14)
                            .background(Color.white.opacity(0.07))
                            .cornerRadius(14)

                            // Scene Cards (Edit Narration, Copy Gemini Pro 3D Prompt, Import Photo/Video, Regenerate)
                            ForEach(project.scenes) { scene in
                                SceneEditorCard(
                                    scene: scene,
                                    onCopyPrompt: { vm.copyGeminiProPrompt(for: scene) },
                                    onRegenerate: { vm.regenerateSceneImage(sceneID: scene.id) },
                                    onNarrationChange: { text in
                                        vm.updateSceneNarration(sceneID: scene.id, newNarration: text)
                                    },
                                    onMotionChange: { motion in
                                        vm.updateSceneMotion(sceneID: scene.id, motion: motion)
                                    },
                                    onPickMedia: { item in
                                        vm.importPickedMedia(item: item, for: scene.id)
                                    }
                                )
                            }

                            // Render Now Button
                            Button {
                                vm.renderCurrentProject()
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "film.fill")
                                    Text(vm.l10n.renderNowButton)
                                        .font(.headline)
                                }
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(
                                    LinearGradient(
                                        colors: [Color.cyan, Color(red: 0.62, green: 0.45, blue: 1.0)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(16)
                            }
                            .disabled(vm.pipelinePhase.isRunning)
                            .opacity(vm.pipelinePhase.isRunning ? 0.5 : 1.0)
                            .padding(.bottom, 24)
                        }
                        .padding(14)
                    }
                } else {
                    VStack(spacing: 14) {
                        Image(systemName: "film.stack")
                            .font(.system(size: 52))
                            .foregroundColor(.cyan.opacity(0.7))
                        Text(vm.l10n.studioEmptyTitle)
                            .font(.title3.bold())
                            .foregroundColor(.white)
                        Text(vm.l10n.studioEmptySubtitle)
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.68))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 28)
                    }
                }
            }
            .navigationTitle(vm.l10n.tabStudio)
            .navigationBarTitleDisplayMode(.inline)
            .fileImporter(
                isPresented: $showStudioSongImporter,
                allowedContentTypes: [.audio],
                allowsMultipleSelection: false
            ) { result in
                vm.importSongAudio(from: result, applyToCurrentProject: true)
            }
        }
    }

    private func projectHeaderCard(_ project: VideoProject) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(project.title)
                    .font(.headline)
                    .foregroundColor(.white)
                Spacer()
                Text("\(project.language.flag) \(project.aspectRatio.rawValue)")
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.cyan.opacity(0.2))
                    .foregroundColor(.cyan)
                    .cornerRadius(8)
            }

            HStack(spacing: 12) {
                Label(project.style.title, systemImage: project.style.icon)
                Label(project.musicMood.label, systemImage: "music.note")
                Label("\(project.scenes.count) \(vm.l10n.scenesLabel)", systemImage: "square.stack.3d.up")
            }
            .font(.caption)
            .foregroundColor(.white.opacity(0.72))

            // Custom Song Attachment Bar (e.g. Indonesian MP3 + Korean 3D Cartoon Subtitles)
            HStack(spacing: 8) {
                Button {
                    showStudioSongImporter = true
                } label: {
                    Label(
                        project.customAudioDisplayName ?? vm.l10n.importSongButton,
                        systemImage: "music.note.list"
                    )
                    .font(.caption2.bold())
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.pink.opacity(0.28))
                    .foregroundColor(.white)
                    .cornerRadius(8)
                }

                if project.customAudioFileName != nil {
                    Button {
                        vm.toggleCurrentProjectMVMode(!project.isMusicVideoMode)
                    } label: {
                        Text(project.isMusicVideoMode ? "MV Lagu Penuh" : "Dubbing + BGM Lagu")
                            .font(.caption2.bold())
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(Color.cyan.opacity(0.22))
                            .foregroundColor(.cyan)
                            .cornerRadius(8)
                    }
                }
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.08))
        .cornerRadius(14)
    }

    private func renderedVideoSection(project: VideoProject, fileName: String) -> some View {
        let videoURL = AnimebotStorage.videoURL(for: fileName)
        return VStack(spacing: 12) {
            InlineVideoPreview(url: videoURL, aspectRatio: project.aspectRatio)

            HStack(spacing: 10) {
                Button {
                    vm.saveVideoToIPhonePhotos(project: project)
                } label: {
                    Label(vm.l10n.saveToPhotos, systemImage: "square.and.arrow.down.fill")
                        .font(.subheadline.bold())
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Color.cyan)
                        .cornerRadius(12)
                }

                ShareLink(item: videoURL) {
                    Label(vm.l10n.shareVideo, systemImage: "square.and.arrow.up")
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        .background(Color.white.opacity(0.14))
                        .cornerRadius(12)
                }
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.07))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.cyan.opacity(0.35), lineWidth: 1)
        )
        .cornerRadius(16)
    }
}

// MARK: - Single Scene Editor Card

private struct SceneEditorCard: View {
    @EnvironmentObject var vm: BotViewModel
    let scene: StoryScene
    let onCopyPrompt: () -> Void
    let onRegenerate: () -> Void
    let onNarrationChange: (String) -> Void
    let onMotionChange: (CameraMotion) -> Void
    let onPickMedia: (PhotosPickerItem) -> Void

    @State private var narrationDraft: String = ""
    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Scene \(scene.index + 1) • \(scene.title)")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                Spacer()
                if !scene.assetSourceTag.isEmpty {
                    Text(scene.assetSourceTag)
                        .font(.caption2.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.purple.opacity(0.35))
                        .foregroundColor(.white)
                        .cornerRadius(6)
                }
            }

            // Visual Thumbnail Preview
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.black.opacity(0.4))
                    .frame(height: 190)

                if scene.isGeneratingAsset {
                    VStack(spacing: 8) {
                        ProgressView().tint(.cyan)
                        Text("Generating 3D...")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                    }
                } else if let imgName = scene.imageFileName,
                          let uiImage = UIImage(contentsOfFile: AnimebotStorage.assetURL(for: imgName).path) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 190)
                        .clipped()
                        .cornerRadius(12)
                } else if scene.importedVideoFileName != nil {
                    VStack(spacing: 6) {
                        Image(systemName: "video.fill")
                            .font(.largeTitle)
                            .foregroundColor(.cyan)
                        Text("Imported Video Clip Ready")
                            .font(.caption.bold())
                            .foregroundColor(.white)
                    }
                } else {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.largeTitle)
                        .foregroundColor(.white.opacity(0.35))
                }
            }

            // Editable Narration Field
            TextField("Narration", text: $narrationDraft, axis: .vertical)
                .font(.caption)
                .foregroundColor(.white)
                .padding(10)
                .background(Color.white.opacity(0.06))
                .cornerRadius(10)
                .onAppear { narrationDraft = scene.narration }
                .onChange(of: narrationDraft) { newVal in
                    onNarrationChange(newVal)
                }

            // Camera Motion Selector
            HStack {
                Label("Camera:", systemImage: "camera.metering.center.weighted")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.7))

                Picker("Camera", selection: Binding(
                    get: { scene.cameraMotion },
                    set: { onMotionChange($0) }
                )) {
                    ForEach(CameraMotion.allCases, id: \.self) { m in
                        Text(m.displayLabel).tag(m)
                    }
                }
                .pickerStyle(.menu)
                .tint(.cyan)

                Spacer()

                Text(String(format: "%.1fs", scene.durationSeconds))
                    .font(.caption2.monospacedDigit())
                    .foregroundColor(.white.opacity(0.65))
            }

            // Action Buttons: Copy 3D Prompt (Gemini Pro), Import from Photos, Regenerate AI
            HStack(spacing: 8) {
                Button(action: onCopyPrompt) {
                    Label(vm.l10n.copyPrompt3D, systemImage: "doc.on.doc")
                        .font(.caption2.bold())
                        .lineLimit(1)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Color.blue.opacity(0.3))
                        .foregroundColor(.white)
                        .cornerRadius(9)
                }

                PhotosPicker(selection: $pickerItem, matching: .any(of: [.images, .videos])) {
                    Label(vm.l10n.importFromPhotos, systemImage: "photo.badge.plus")
                        .font(.caption2.bold())
                        .lineLimit(1)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Color.purple.opacity(0.35))
                        .foregroundColor(.white)
                        .cornerRadius(9)
                }
                .onChange(of: pickerItem) { newItem in
                    if let item = newItem {
                        onPickMedia(item)
                        pickerItem = nil
                    }
                }

                Spacer()

                Button(action: onRegenerate) {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption.bold())
                        .padding(8)
                        .background(Color.cyan.opacity(0.25))
                        .foregroundColor(.cyan)
                        .cornerRadius(9)
                }
                .disabled(scene.isGeneratingAsset)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
    }
}

// MARK: - Inline AVPlayer Wrapper

struct InlineVideoPreview: View {
    let url: URL
    let aspectRatio: AspectRatioMode
    @State private var player: AVPlayer?

    var body: some View {
        let ratio: CGFloat = {
            switch aspectRatio {
            case .vertical9x16: return 9.0 / 16.0
            case .landscape16x9: return 16.0 / 9.0
            case .square1x1: return 1.0
            }
        }()

        Group {
            if let player = player {
                VideoPlayer(player: player)
                    .aspectRatio(ratio, contentMode: .fit)
                    .frame(maxHeight: 360)
                    .cornerRadius(14)
            } else {
                ProgressView()
                    .frame(height: 220)
            }
        }
        .onAppear {
            player = AVPlayer(url: url)
        }
        .onDisappear {
            player?.pause()
        }
    }
}
