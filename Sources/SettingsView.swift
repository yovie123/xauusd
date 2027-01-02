import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var vm: BotViewModel

    private let geminiModels = [
        ("gemini-3.8-flash", "Gemini 3.8 Flash (Terbaru & Cepat)"),
        ("gemini-3.8-flash-lite", "Gemini 3.8 Flash-Lite (Hemat & Cepat)"),
        ("auto", "Auto-Detect Model Aktif Terbaru"),
        ("gemini-2.5-flash", "Gemini 2.5 Flash (Cadangan)")
    ]

    var body: some View {
        NavigationStack {
            Form {
                // 1. Gemini AI Connection
                Section {
                    SecureField("AIzaSy...", text: $vm.geminiAPIKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)

                    Link(destination: URL(string: "https://aistudio.google.com/apikey")!) {
                        Label(vm.l10n.getGeminiKeyButton, systemImage: "safari.fill")
                            .foregroundColor(.cyan)
                            .font(.subheadline.weight(.semibold))
                    }

                    Picker("Model Gemini", selection: $vm.settings.geminiModel) {
                        ForEach(geminiModels, id: \.0) { model in
                            Text(model.1).tag(model.0)
                        }
                    }
                    .onChange(of: vm.settings.geminiModel) { _ in vm.saveSettings() }

                    Button {
                        vm.saveAPIKeys()
                    } label: {
                        Label(vm.l10n.saveKeyButton, systemImage: "checkmark.shield.fill")
                            .frame(maxWidth: .infinity)
                            .font(.subheadline.bold())
                    }
                    .tint(.cyan)
                } header: {
                    Text(vm.l10n.settingsGeminiSection)
                } footer: {
                    Text(vm.l10n.geminiKeyHelper)
                }

                // 2. Autonomous Asset Sourcing & Voice
                Section(vm.l10n.settingsMediaSection) {
                    Picker("3D Asset Engine", selection: $vm.settings.assetSourceMode) {
                        ForEach(AssetSourceMode.allCases) { mode in
                            Text(mode.localizedTitle(vm.settings.uiLanguage)).tag(mode)
                        }
                    }
                    .onChange(of: vm.settings.assetSourceMode) { _ in vm.saveSettings() }

                    Picker("Voice / Dubbing", selection: $vm.settings.voiceEngineMode) {
                        ForEach(VoiceEngineMode.allCases) { mode in
                            Text(mode.localizedTitle(vm.settings.uiLanguage)).tag(mode)
                        }
                    }
                    .onChange(of: vm.settings.voiceEngineMode) { _ in vm.saveSettings() }

                    SecureField("Pixabay API Key (Opsional - Cari Stok)", text: $vm.pixabayAPIKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)

                    Toggle(vm.l10n.subtitlesToggle, isOn: $vm.settings.enableSubtitles)
                        .onChange(of: vm.settings.enableSubtitles) { _ in vm.saveSettings() }

                    Toggle(vm.l10n.bgmToggle, isOn: $vm.settings.enableBGM)
                        .onChange(of: vm.settings.enableBGM) { _ in vm.saveSettings() }

                    Toggle(vm.l10n.watermarkToggle, isOn: $vm.settings.enableWatermark)
                        .onChange(of: vm.settings.enableWatermark) { _ in vm.saveSettings() }
                }

                // 3. Multilingual UI & Video Language (Indonesia, English, South Korean)
                Section(vm.l10n.settingsAppSection) {
                    Picker("Bahasa Aplikasi / UI", selection: $vm.settings.uiLanguage) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text("\(lang.flag) \(lang.displayName)").tag(lang)
                        }
                    }
                    .onChange(of: vm.settings.uiLanguage) { _ in vm.saveSettings() }

                    Picker("Bahasa Video Default", selection: $vm.settings.videoLanguage) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text("\(lang.flag) \(lang.displayName)").tag(lang)
                        }
                    }
                    .onChange(of: vm.settings.videoLanguage) { _ in vm.saveSettings() }
                }

                // 4. App Info
                Section("Animebot 3D") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.1 (iOS Native Unsigned IPA)")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Languages")
                        Spacer()
                        Text("🇮🇩 ID • 🇺🇸 EN • 🇰🇷 KR")
                            .foregroundColor(.cyan)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(red: 0.05, green: 0.05, blue: 0.12))
            .navigationTitle(vm.l10n.tabSettings)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
