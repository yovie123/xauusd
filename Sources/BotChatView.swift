import SwiftUI
import UniformTypeIdentifiers

struct BotChatView: View {
    @EnvironmentObject var vm: BotViewModel
    @FocusState private var isInputFocused: Bool
    @State private var showSongImporter: Bool = false

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.06, green: 0.05, blue: 0.14),
                        Color(red: 0.09, green: 0.07, blue: 0.20),
                        Color(red: 0.05, green: 0.05, blue: 0.11)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    // API Key Banner if missing
                    if !vm.hasGeminiKey {
                        Button {
                            vm.selectedTab = 3
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "key.fill")
                                    .foregroundColor(.yellow)
                                Text(vm.l10n.missingKeyBanner)
                                    .font(.caption.weight(.semibold))
                                    .foregroundColor(.white)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.bold())
                                    .foregroundColor(.cyan)
                            }
                            .padding(12)
                            .background(Color.orange.opacity(0.22))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.orange.opacity(0.55), lineWidth: 1)
                            )
                            .cornerRadius(12)
                        }
                        .padding(.horizontal, 14)
                        .padding(.top, 8)
                    }

                    // Chat Messages + Quick Ideas
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 12) {
                                ForEach(vm.messages) { msg in
                                    chatBubble(msg)
                                        .id(msg.id)
                                }

                                if vm.pipelinePhase.isRunning {
                                    pipelineProgressCard
                                        .id("pipeline_card")
                                }

                                if vm.messages.count <= 2 && !vm.pipelinePhase.isRunning {
                                    quickIdeasSection
                                }
                            }
                            .padding(14)
                        }
                        .onChange(of: vm.messages.count) { _ in
                            if let lastID = vm.messages.last?.id {
                                withAnimation {
                                    proxy.scrollTo(lastID, anchor: .bottom)
                                }
                            }
                        }
                    }

                    // Studio Controls + Prompt Composer
                    composerDeck
                }
            }
            .navigationTitle("Animebot 3D")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        vm.openIdeaBrainstormer()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "lightbulb.max.fill")
                                .font(.caption.bold())
                            Text(vm.l10n.askAIIdeasButton)
                                .font(.caption.bold())
                        }
                        .foregroundColor(.yellow)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Color.yellow.opacity(0.16))
                        .overlay(
                            Capsule().stroke(Color.yellow.opacity(0.45), lineWidth: 1)
                        )
                        .clipShape(Capsule())
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        ForEach(AppLanguage.allCases) { lang in
                            Button {
                                vm.settings.videoLanguage = lang
                                vm.saveSettings()
                            } label: {
                                if vm.settings.videoLanguage == lang {
                                    Label("\(lang.flag) \(lang.displayName)", systemImage: "checkmark")
                                } else {
                                    Text("\(lang.flag) \(lang.displayName)")
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(vm.settings.videoLanguage.flag)
                            Text(vm.settings.videoLanguage.shortLabel)
                                .font(.caption.bold())
                                .foregroundColor(.cyan)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
            }
            .sheet(isPresented: $vm.showIdeaSheet) {
                AIIdeaBrainstormSheet()
                    .environmentObject(vm)
            }
            .fileImporter(
                isPresented: $showSongImporter,
                allowedContentTypes: [.audio],
                allowsMultipleSelection: false
            ) { result in
                vm.importSongAudio(from: result, applyToCurrentProject: false)
            }
        }
    }

    // MARK: - Subviews

    private func chatBubble(_ msg: BotChatMessage) -> some View {
        HStack {
            if msg.isUser { Spacer(minLength: 36) }

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: msg.isUser ? "person.fill" : "sparkles")
                        .font(.caption2.bold())
                        .foregroundColor(msg.isUser ? .white : .cyan)
                    Text(msg.isUser ? "You" : "Animebot 3D")
                        .font(.caption2.bold())
                        .foregroundColor(.white.opacity(0.75))
                }

                Text(msg.text)
                    .font(.subheadline)
                    .foregroundColor(.white)
                    .fixedSize(horizontal: false, vertical: true)

                if let projectID = msg.linkedProjectID {
                    Button {
                        vm.openProjectInStudio(projectID)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "film.stack.fill")
                            Text(vm.l10n.tabStudio)
                                .font(.caption.bold())
                        }
                        .foregroundColor(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(
                            LinearGradient(colors: [.cyan, Color(red: 0.55, green: 0.92, blue: 1.0)], startPoint: .leading, endPoint: .trailing)
                        )
                        .cornerRadius(9)
                    }
                }
            }
            .padding(12)
            .background(
                msg.isUser
                    ? AnyShapeStyle(LinearGradient(colors: [Color.purple.opacity(0.75), Color.blue.opacity(0.65)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    : AnyShapeStyle(Color.white.opacity(0.09))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(msg.isUser ? Color.purple.opacity(0.5) : Color.cyan.opacity(0.25), lineWidth: 1)
            )
            .cornerRadius(16)

            if !msg.isUser { Spacer(minLength: 36) }
        }
    }

    private var pipelineProgressCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ProgressView()
                    .tint(.cyan)
                Text(vm.l10n.pipelineStatus(vm.pipelinePhase))
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
            }

            if case .renderingVideo(let progress) = vm.pipelinePhase {
                ProgressView(value: progress, total: 1.0)
                    .tint(.cyan)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.cyan.opacity(0.12))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.cyan.opacity(0.45), lineWidth: 1)
        )
        .cornerRadius(14)
    }

    private var quickIdeasSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Highlighted AI Brainstorm Banner
            Button {
                vm.openIdeaBrainstormer()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "lightbulb.max.fill")
                        .font(.title3)
                        .foregroundColor(.yellow)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(vm.l10n.askAIIdeasButton)
                            .font(.subheadline.bold())
                            .foregroundColor(.white)
                        Text(vm.l10n.aiIdeasHeader)
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.75))
                    }
                    Spacer()
                    Image(systemName: "sparkles")
                        .foregroundColor(.cyan)
                }
                .padding(12)
                .background(
                    LinearGradient(
                        colors: [Color.purple.opacity(0.45), Color.blue.opacity(0.35)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.yellow.opacity(0.45), lineWidth: 1)
                )
                .cornerRadius(12)
            }

            Text(vm.l10n.quickIdeasTitle)
                .font(.caption.bold())
                .foregroundColor(.cyan)
                .padding(.top, 4)

            ForEach(vm.l10n.quickIdeas, id: \.self) { idea in
                Button {
                    vm.promptText = idea
                } label: {
                    HStack {
                        Image(systemName: "wand.and.stars")
                            .foregroundColor(.purple)
                        Text(idea)
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.9))
                            .multilineTextAlignment(.leading)
                        Spacer()
                    }
                    .padding(10)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(10)
                }
            }
        }
        .padding(.top, 4)
    }

    private var composerDeck: some View {
        VStack(spacing: 10) {
            if vm.contentMode == .songMusicVideo || vm.pendingAudioDisplayName != nil {
                HStack(spacing: 8) {
                    Image(systemName: "music.note")
                        .foregroundColor(.pink)
                    Text(vm.pendingAudioDisplayName ?? vm.l10n.songModeNotice)
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.white.opacity(0.9))
                        .lineLimit(1)
                    Spacer()
                    if vm.pendingAudioDisplayName != nil {
                        Button {
                            vm.clearPendingSong()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.white.opacity(0.65))
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.pink.opacity(0.22))
                .cornerRadius(10)
                .padding(.horizontal, 14)
            }

            // Horizontal compact options strip
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    // AI Ideas Quick Button
                    Button {
                        vm.openIdeaBrainstormer()
                    } label: {
                        optionPill(icon: "lightbulb.fill", title: vm.l10n.askAIIdeasButton, color: .yellow)
                    }

                    // Mode Toggle: Story 3D vs Song MV 3D
                    Button {
                        vm.contentMode = (vm.contentMode == .storyCartoon) ? .songMusicVideo : .storyCartoon
                    } label: {
                        optionPill(
                            icon: vm.contentMode.icon,
                            title: vm.contentMode.localizedTitle(vm.settings.uiLanguage),
                            color: vm.contentMode == .songMusicVideo ? .pink : .teal
                        )
                    }

                    // Import Custom Song (MP3/M4A)
                    Button {
                        showSongImporter = true
                    } label: {
                        optionPill(
                            icon: "music.note.list",
                            title: vm.pendingAudioDisplayName != nil ? "Lagu OK" : vm.l10n.importSongButton,
                            color: .pink
                        )
                    }

                    // 3D Style Picker
                    Menu {
                        ForEach(CartoonStyle3D.allCases) { style in
                            Button {
                                vm.selectedStyle = style
                            } label: {
                                Label(style.title, systemImage: style.icon)
                            }
                        }
                    } label: {
                        optionPill(icon: vm.selectedStyle.icon, title: vm.selectedStyle.title, color: .purple)
                    }

                    // Aspect Ratio Picker
                    Menu {
                        ForEach(AspectRatioMode.allCases) { ratio in
                            Button(ratio.label) {
                                vm.selectedAspectRatio = ratio
                            }
                        }
                    } label: {
                        optionPill(icon: "aspectratio", title: vm.selectedAspectRatio.rawValue, color: .cyan)
                    }

                    // Scene Count Picker
                    Menu {
                        ForEach([3, 4, 5, 6, 8], id: \.self) { count in
                            Button("\(count) \(vm.l10n.scenesLabel)") {
                                vm.sceneCount = count
                            }
                        }
                    } label: {
                        optionPill(icon: "square.stack.3d.up.fill", title: "\(vm.sceneCount) \(vm.l10n.scenesLabel)", color: .indigo)
                    }

                    // Auto Render Toggle Pill
                    Button {
                        vm.autoRenderAfterAssets.toggle()
                    } label: {
                        optionPill(
                            icon: vm.autoRenderAfterAssets ? "bolt.fill" : "slider.horizontal.3",
                            title: vm.autoRenderAfterAssets ? vm.l10n.autoRenderLabel : "Studio Edit",
                            color: vm.autoRenderAfterAssets ? .green : .gray
                        )
                    }
                }
                .padding(.horizontal, 14)
            }

            // Input TextField + Send Button
            HStack(spacing: 10) {
                TextField(vm.l10n.promptPlaceholder, text: $vm.promptText, axis: .vertical)
                    .lineLimit(1...4)
                    .focused($isInputFocused)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.09))
                    .cornerRadius(16)
                    .foregroundColor(.white)

                Button {
                    isInputFocused = false
                    vm.submitBotCommand()
                } label: {
                    Image(systemName: vm.pipelinePhase.isRunning ? "hourglass" : "paperplane.fill")
                        .font(.headline)
                        .foregroundColor(.black)
                        .frame(width: 44, height: 44)
                        .background(
                            LinearGradient(
                                colors: [Color.cyan, Color(red: 0.65, green: 0.45, blue: 1.0)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(Circle())
                }
                .disabled(vm.pipelinePhase.isRunning || vm.promptText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity((vm.pipelinePhase.isRunning || vm.promptText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) ? 0.45 : 1.0)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 10)
        }
        .padding(.top, 10)
        .background(Color(red: 0.08, green: 0.07, blue: 0.17).opacity(0.96))
        .overlay(
            Rectangle()
                .frame(height: 1)
                .foregroundColor(Color.white.opacity(0.08)),
            alignment: .top
        )
    }

    private func optionPill(icon: String, title: String, color: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.caption2.bold())
            Text(title)
                .font(.caption.weight(.semibold))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(color.opacity(0.28))
        .overlay(
            Capsule().stroke(color.opacity(0.55), lineWidth: 1)
        )
        .clipShape(Capsule())
    }
}

// MARK: - AI Idea Brainstormer Sheet (Gemini Generates 5 Viral 3D Ideas)

struct AIIdeaBrainstormSheet: View {
    @EnvironmentObject var vm: BotViewModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.05, green: 0.05, blue: 0.13).ignoresSafeArea()

                VStack(spacing: 12) {
                    // Category Selector Pills
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(IdeaCategory.allCases) { category in
                                let active = vm.selectedIdeaCategory == category
                                Button {
                                    vm.selectedIdeaCategory = category
                                    vm.fetchAIIdeas()
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: category.icon)
                                            .font(.caption2.bold())
                                        Text(category.localizedTitle(vm.settings.uiLanguage))
                                            .font(.caption.weight(.semibold))
                                    }
                                    .foregroundColor(active ? .black : .white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(active ? Color.yellow : Color.white.opacity(0.1))
                                    .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                    }
                    .padding(.top, 6)

                    // Optional Topic Keyword Filter + Shuffle Button
                    HStack(spacing: 8) {
                        TextField("Topik opsional (misal: kucing, sekolah, ninja)...", text: $vm.ideaTopicHint)
                            .font(.caption)
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Color.white.opacity(0.08))
                            .cornerRadius(12)

                        Button {
                            vm.fetchAIIdeas()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                Text(vm.l10n.refreshIdeasButton)
                            }
                            .font(.caption.bold())
                            .foregroundColor(.black)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Color.cyan)
                            .cornerRadius(12)
                        }
                        .disabled(vm.isGeneratingIdeas)
                    }
                    .padding(.horizontal, 14)

                    // Ideas Feed
                    if vm.isGeneratingIdeas {
                        Spacer()
                        VStack(spacing: 14) {
                            ProgressView()
                                .scaleEffect(1.3)
                                .tint(.yellow)
                            Text(vm.l10n.generatingIdeasText)
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.white.opacity(0.9))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 24)
                        }
                        Spacer()
                    } else if vm.generatedIdeas.isEmpty {
                        Spacer()
                        Button {
                            vm.fetchAIIdeas()
                        } label: {
                            Label(vm.l10n.askAIIdeasButton, systemImage: "sparkles")
                                .font(.headline)
                                .foregroundColor(.black)
                                .padding(.horizontal, 22)
                                .padding(.vertical, 12)
                                .background(Color.yellow)
                                .cornerRadius(14)
                        }
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                ForEach(vm.generatedIdeas) { idea in
                                    ideaCard(idea)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.bottom, 20)
                        }
                    }
                }
            }
            .navigationTitle(vm.l10n.aiIdeasHeader)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.cyan)
                }
            }
        }
    }

    private func ideaCard(_ idea: AIVideoIdea) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(idea.title)
                    .font(.headline)
                    .foregroundColor(.white)
                Spacer()
                Text(idea.suggestedStyle.title)
                    .font(.caption2.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.purple.opacity(0.4))
                    .foregroundColor(.white)
                    .cornerRadius(7)
            }

            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "quote.opening")
                    .font(.caption2)
                    .foregroundColor(.yellow)
                Text(idea.hook)
                    .font(.caption.italic())
                    .foregroundColor(.yellow.opacity(0.95))
            }

            Text(idea.fullPrompt)
                .font(.caption)
                .foregroundColor(.white.opacity(0.82))
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                Button {
                    vm.applyAIIdea(idea, runImmediately: false)
                } label: {
                    Label(vm.l10n.usePromptButton, systemImage: "text.cursor")
                        .font(.caption.bold())
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Color.white.opacity(0.12))
                        .cornerRadius(10)
                }

                Button {
                    vm.applyAIIdea(idea, runImmediately: true)
                } label: {
                    Label(vm.l10n.makeNowButton, systemImage: "bolt.fill")
                        .font(.caption.bold())
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            LinearGradient(colors: [.cyan, .yellow], startPoint: .leading, endPoint: .trailing)
                        )
                        .cornerRadius(10)
                }
            }
            .padding(.top, 2)
        }
        .padding(14)
        .background(Color.white.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.cyan.opacity(0.25), lineWidth: 1)
        )
        .cornerRadius(14)
    }
}
