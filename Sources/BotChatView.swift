import SwiftUI

struct BotChatView: View {
    @EnvironmentObject var vm: BotViewModel
    @FocusState private var isInputFocused: Bool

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
            Text(vm.l10n.quickIdeasTitle)
                .font(.caption.bold())
                .foregroundColor(.cyan)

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
            // Horizontal compact options strip
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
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
