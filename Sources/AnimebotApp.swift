import SwiftUI

@main
struct AnimebotApp: App {
    @StateObject private var viewModel = BotViewModel()

    var body: some Scene {
        WindowGroup {
            MainTabRootView()
                .environmentObject(viewModel)
                .preferredColorScheme(.dark)
        }
    }
}

struct MainTabRootView: View {
    @EnvironmentObject var vm: BotViewModel

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $vm.selectedTab) {
                BotChatView()
                    .tabItem {
                        Label(vm.l10n.tabBot, systemImage: "sparkles.tv.fill")
                    }
                    .tag(0)

                StoryboardStudioView()
                    .tabItem {
                        Label(vm.l10n.tabStudio, systemImage: "film.stack.fill")
                    }
                    .tag(1)

                GalleryView()
                    .tabItem {
                        Label(vm.l10n.tabGallery, systemImage: "play.rectangle.on.rectangle.fill")
                    }
                    .tag(2)

                SettingsView()
                    .tabItem {
                        Label(vm.l10n.tabSettings, systemImage: "gearshape.fill")
                    }
                    .tag(3)
            }
            .tint(Color(red: 0.35, green: 0.85, blue: 1.0))

            if let toast = vm.toastMessage {
                Text(toast)
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(Color(red: 0.16, green: 0.14, blue: 0.32).opacity(0.95))
                            .overlay(
                                Capsule().stroke(Color.cyan.opacity(0.6), lineWidth: 1)
                            )
                    )
                    .shadow(color: .black.opacity(0.45), radius: 10, y: 4)
                    .padding(.top, 56)
                    .padding(.horizontal, 20)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .animation(.spring(response: 0.35, dampingFraction: 0.85), value: vm.toastMessage)
            }
        }
    }
}
