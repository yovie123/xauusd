import SwiftUI
import UIKit
import AVKit

struct GalleryView: View {
    @EnvironmentObject var vm: BotViewModel
    @State private var playingProject: VideoProject?

    private var renderedProjects: [VideoProject] {
        vm.savedProjects.filter { $0.renderedVideoFileName != nil }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.05, green: 0.05, blue: 0.12).ignoresSafeArea()

                if renderedProjects.isEmpty {
                    VStack(spacing: 14) {
                        Image(systemName: "play.rectangle.on.rectangle")
                            .font(.system(size: 52))
                            .foregroundColor(.cyan.opacity(0.65))
                        Text(vm.l10n.galleryEmptyTitle)
                            .font(.title3.bold())
                            .foregroundColor(.white)
                        Text(vm.l10n.galleryEmptySubtitle)
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.68))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 28)
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 14) {
                            ForEach(renderedProjects) { project in
                                galleryCard(project)
                            }
                        }
                        .padding(14)
                    }
                }
            }
            .navigationTitle(vm.l10n.tabGallery)
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $playingProject) { project in
                if let fileName = project.renderedVideoFileName {
                    FullVideoPlayerSheet(project: project, videoURL: AnimebotStorage.videoURL(for: fileName))
                        .environmentObject(vm)
                }
            }
        }
    }

    private func galleryCard(_ project: VideoProject) -> some View {
        let thumbImage: UIImage? = {
            if let firstImg = project.scenes.first?.imageFileName {
                return UIImage(contentsOfFile: AnimebotStorage.assetURL(for: firstImg).path)
            }
            return nil
        }()

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ZStack {
                    if let img = thumbImage {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 84, height: 100)
                            .clipped()
                            .cornerRadius(12)
                    } else {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.purple.opacity(0.3))
                            .frame(width: 84, height: 100)
                    }
                    Image(systemName: "play.circle.fill")
                        .font(.title)
                        .foregroundColor(.white.opacity(0.92))
                        .shadow(radius: 6)
                }
                .onTapGesture {
                    playingProject = project
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(project.title)
                        .font(.headline)
                        .foregroundColor(.white)
                        .lineLimit(2)

                    Text("\(project.language.flag) \(project.style.title) • \(project.aspectRatio.rawValue)")
                        .font(.caption)
                        .foregroundColor(.cyan)

                    Text(project.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.6))

                    HStack(spacing: 8) {
                        Button {
                            playingProject = project
                        } label: {
                            Label("Play", systemImage: "play.fill")
                                .font(.caption2.bold())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.cyan)
                                .foregroundColor(.black)
                                .cornerRadius(8)
                        }

                        Button {
                            vm.saveVideoToIPhonePhotos(project: project)
                        } label: {
                            Image(systemName: "square.and.arrow.down")
                                .font(.caption.bold())
                                .padding(7)
                                .background(Color.white.opacity(0.12))
                                .foregroundColor(.white)
                                .cornerRadius(8)
                        }

                        if let videoName = project.renderedVideoFileName {
                            ShareLink(item: AnimebotStorage.videoURL(for: videoName)) {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.caption.bold())
                                    .padding(7)
                                    .background(Color.white.opacity(0.12))
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                            }
                        }

                        Spacer()

                        Button(role: .destructive) {
                            vm.deleteProject(project)
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption.bold())
                                .padding(7)
                                .background(Color.red.opacity(0.22))
                                .foregroundColor(.red)
                                .cornerRadius(8)
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.08))
        .cornerRadius(16)
    }
}

private struct FullVideoPlayerSheet: View {
    @EnvironmentObject var vm: BotViewModel
    @Environment(\.dismiss) var dismiss
    let project: VideoProject
    let videoURL: URL
    @State private var player: AVPlayer?

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                if let player = player {
                    VideoPlayer(player: player)
                        .cornerRadius(14)
                        .padding(.horizontal)
                }

                HStack(spacing: 12) {
                    Button {
                        vm.saveVideoToIPhonePhotos(project: project)
                    } label: {
                        Label(vm.l10n.saveToPhotos, systemImage: "square.and.arrow.down.fill")
                            .font(.subheadline.bold())
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.cyan)
                            .cornerRadius(12)
                    }

                    ShareLink(item: videoURL) {
                        Label(vm.l10n.shareVideo, systemImage: "square.and.arrow.up")
                            .font(.subheadline.bold())
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(Color.white.opacity(0.15))
                            .cornerRadius(12)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 12)
            }
            .background(Color(red: 0.05, green: 0.05, blue: 0.12).ignoresSafeArea())
            .navigationTitle(project.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.cyan)
                }
            }
            .onAppear {
                let p = AVPlayer(url: videoURL)
                self.player = p
                p.play()
            }
            .onDisappear {
                player?.pause()
            }
        }
    }
}
