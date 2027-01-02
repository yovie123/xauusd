import Foundation
import CoreGraphics

// MARK: - Supported Languages (Indonesia, English, South Korean)

enum AppLanguage: String, CaseIterable, Codable, Identifiable {
    case indonesian = "id"
    case english = "en"
    case korean = "ko"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .indonesian: return "Bahasa Indonesia"
        case .english: return "English"
        case .korean: return "한국어 (Korea)"
        }
    }

    var shortLabel: String {
        switch self {
        case .indonesian: return "ID"
        case .english: return "EN"
        case .korean: return "KR"
        }
    }

    var flag: String {
        switch self {
        case .indonesian: return "🇮🇩"
        case .english: return "🇺🇸"
        case .korean: return "🇰🇷"
        }
    }

    var bcp47Code: String {
        switch self {
        case .indonesian: return "id-ID"
        case .english: return "en-US"
        case .korean: return "ko-KR"
        }
    }

    var promptLanguageInstruction: String {
        switch self {
        case .indonesian: return "Natural, expressive Bahasa Indonesia suitable for engaging cartoon storytelling"
        case .english: return "Natural, expressive English suitable for engaging cartoon storytelling"
        case .korean: return "Natural, expressive South Korean (한국어, 해요체) suitable for engaging cartoon storytelling"
        }
    }
}

// MARK: - 3D Cartoon Visual Styles

enum CartoonStyle3D: String, CaseIterable, Codable, Identifiable {
    case pixar3D = "pixar3d"
    case anime3DCGI = "anime3d"
    case chibi3D = "chibi3d"
    case cyberpunk3D = "cyberpunk3d"
    case claymation3D = "clay3d"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pixar3D: return "Pixar / Disney 3D"
        case .anime3DCGI: return "3D Anime CGI"
        case .chibi3D: return "3D Chibi Cute"
        case .cyberpunk3D: return "3D Sci-Fi Anime"
        case .claymation3D: return "3D Clay Cartoon"
        }
    }

    var icon: String {
        switch self {
        case .pixar3D: return "sparkles"
        case .anime3DCGI: return "star.circle.fill"
        case .chibi3D: return "heart.circle.fill"
        case .cyberpunk3D: return "bolt.circle.fill"
        case .claymation3D: return "cube.fill"
        }
    }

    var promptDescriptor: String {
        switch self {
        case .pixar3D:
            return "Pixar and Disney 3D animated movie still, Octane render, soft global illumination, expressive big 3D eyes, smooth subsurface scattering skin, rich cinematic colors, depth of field, ultra detailed 3D CGI cartoon"
        case .anime3DCGI:
            return "High-budget 3D anime CGI movie frame, Makoto Shinkai inspired lighting mixed with Unreal Engine 5 stylized 3D anime shaders, vibrant sky, dramatic rim lighting, expressive anime 3D character render"
        case .chibi3D:
            return "Adorable 3D chibi cartoon figurine style, Blender Cycles render, pastel studio lighting, glossy cute proportions, soft shadows, playful kawaii 3D animated short"
        case .cyberpunk3D:
            return "Futuristic 3D anime sci-fi cartoon render, neon cyan and magenta reflections, sleek stylized 3D characters, volumetric lighting, cinematic 3D animated series frame"
        case .claymation3D:
            return "Charming 3D stop-motion clay animation style, soft handmade clay texture, miniature studio lighting, tactile cozy cartoon world, high detail 3D render"
        }
    }
}

// MARK: - Aspect Ratio

enum AspectRatioMode: String, CaseIterable, Codable, Identifiable {
    case vertical9x16 = "9:16"
    case landscape16x9 = "16:9"
    case square1x1 = "1:1"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .vertical9x16: return "9:16 Shorts / TikTok"
        case .landscape16x9: return "16:9 YouTube"
        case .square1x1: return "1:1 Feed"
        }
    }

    var renderSize: CGSize {
        switch self {
        case .vertical9x16: return CGSize(width: 720, height: 1280)
        case .landscape16x9: return CGSize(width: 1280, height: 720)
        case .square1x1: return CGSize(width: 960, height: 960)
        }
    }

    var imageDimensions: (width: Int, height: Int) {
        switch self {
        case .vertical9x16: return (768, 1344)
        case .landscape16x9: return (1344, 768)
        case .square1x1: return (1024, 1024)
        }
    }

    var promptHint: String {
        switch self {
        case .vertical9x16: return "vertical 9:16 portrait composition, framed for mobile shorts"
        case .landscape16x9: return "widescreen 16:9 cinematic horizontal composition"
        case .square1x1: return "balanced 1:1 square composition"
        }
    }
}

// MARK: - Asset Source Mode

enum AssetSourceMode: String, CaseIterable, Codable, Identifiable {
    case auto3DHybrid = "hybrid"
    case geminiImageOnly = "gemini_image"
    case freePollinations3D = "pollinations"
    case stockSearchAuto = "stock_search"

    var id: String { rawValue }

    func localizedTitle(_ lang: AppLanguage) -> String {
        switch self {
        case .auto3DHybrid:
            switch lang {
            case .indonesian: return "Auto 3D (Gemini + Fallback Gratis)"
            case .english: return "Auto 3D (Gemini + Free Fallback)"
            case .korean: return "자동 3D (Gemini + 무료 백업)"
            }
        case .geminiImageOnly:
            switch lang {
            case .indonesian: return "Gemini 3D Image Saja"
            case .english: return "Gemini 3D Image Only"
            case .korean: return "Gemini 3D 이미지 전용"
            }
        case .freePollinations3D:
            switch lang {
            case .indonesian: return "AI 3D Gratis (Hemat Kuota Gemini)"
            case .english: return "Free 3D AI (Save Gemini Quota)"
            case .korean: return "무료 3D AI (Gemini 할당량 절약)"
            }
        case .stockSearchAuto:
            switch lang {
            case .indonesian: return "AI Cari Stok Internet + 3D"
            case .english: return "AI Auto Stock Search + 3D"
            case .korean: return "AI 인터넷 소재 자동 검색 + 3D"
            }
        }
    }
}

// MARK: - Voice / TTS Mode

enum VoiceEngineMode: String, CaseIterable, Codable, Identifiable {
    case autoGeminiWithIOSFallback = "auto"
    case iosNativeOnly = "ios_native"
    case geminiTTSOnly = "gemini_tts"

    var id: String { rawValue }

    func localizedTitle(_ lang: AppLanguage) -> String {
        switch self {
        case .autoGeminiWithIOSFallback:
            switch lang {
            case .indonesian: return "Auto (Gemini AI Voice + iOS Fallback)"
            case .english: return "Auto (Gemini AI Voice + iOS Fallback)"
            case .korean: return "자동 (Gemini AI 음성 + iOS 백업)"
            }
        case .iosNativeOnly:
            switch lang {
            case .indonesian: return "Suara iPhone Bawaan (Offline & Cepat)"
            case .english: return "iPhone Native Voice (Offline & Fast)"
            case .korean: return "아이폰 기본 음성 (오프라인 & 빠름)"
            }
        case .geminiTTSOnly:
            switch lang {
            case .indonesian: return "Gemini AI Voice Saja"
            case .english: return "Gemini AI Voice Only"
            case .korean: return "Gemini AI 음성 전용"
            }
        }
    }
}

// MARK: - Camera Motion & Music Mood

enum CameraMotion: String, CaseIterable, Codable {
    case zoomIn = "zoom_in"
    case zoomOut = "zoom_out"
    case panLeft = "pan_left"
    case panRight = "pan_right"
    case diagonalDrift = "diagonal_drift"

    var displayLabel: String {
        switch self {
        case .zoomIn: return "Zoom In"
        case .zoomOut: return "Zoom Out"
        case .panLeft: return "Pan Left"
        case .panRight: return "Pan Right"
        case .diagonalDrift: return "3D Drift"
        }
    }
}

enum MusicMood: String, CaseIterable, Codable, Identifiable {
    case cheerful = "cheerful"
    case epic = "epic"
    case cozy = "cozy"
    case mystery = "mystery"
    case cute = "cute"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .cheerful: return "Cheerful"
        case .epic: return "Epic Adventure"
        case .cozy: return "Cozy / Warm"
        case .mystery: return "Mystery / Sci-Fi"
        case .cute: return "Cute / Playful"
        }
    }
}

// MARK: - Content Creation Mode (Story Cartoon vs Song / Lyrics MV)

enum ContentMode: String, CaseIterable, Codable, Identifiable {
    case storyCartoon = "story"
    case songMusicVideo = "song_mv"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .storyCartoon: return "sparkles.tv.fill"
        case .songMusicVideo: return "music.note.tv.fill"
        }
    }

    func localizedTitle(_ lang: AppLanguage) -> String {
        switch self {
        case .storyCartoon:
            switch lang {
            case .indonesian: return "Cerita 3D"
            case .english: return "3D Story"
            case .korean: return "3D 스토리"
            }
        case .songMusicVideo:
            switch lang {
            case .indonesian: return "MV Lagu 3D"
            case .english: return "3D Song MV"
            case .korean: return "3D 노래 MV"
            }
        }
    }
}

// MARK: - Scene & Project Models

struct StoryScene: Identifiable, Codable {
    let id: UUID
    var index: Int
    var title: String
    var narration: String
    var visualPrompt3D: String
    var stockKeywords: String
    var cameraMotion: CameraMotion
    var durationSeconds: Double
    var imageFileName: String?
    var importedVideoFileName: String?
    var audioFileName: String?
    var assetSourceTag: String
    var isGeneratingAsset: Bool

    init(
        id: UUID = UUID(),
        index: Int,
        title: String,
        narration: String,
        visualPrompt3D: String,
        stockKeywords: String,
        cameraMotion: CameraMotion = .zoomIn,
        durationSeconds: Double = 5.0,
        imageFileName: String? = nil,
        importedVideoFileName: String? = nil,
        audioFileName: String? = nil,
        assetSourceTag: String = "",
        isGeneratingAsset: Bool = false
    ) {
        self.id = id
        self.index = index
        self.title = title
        self.narration = narration
        self.visualPrompt3D = visualPrompt3D
        self.stockKeywords = stockKeywords
        self.cameraMotion = cameraMotion
        self.durationSeconds = durationSeconds
        self.imageFileName = imageFileName
        self.importedVideoFileName = importedVideoFileName
        self.audioFileName = audioFileName
        self.assetSourceTag = assetSourceTag
        self.isGeneratingAsset = isGeneratingAsset
    }
}

struct VideoProject: Identifiable, Codable {
    let id: UUID
    var title: String
    var userPrompt: String
    var language: AppLanguage
    var style: CartoonStyle3D
    var aspectRatio: AspectRatioMode
    var musicMood: MusicMood
    var characterSheet: String
    var scenes: [StoryScene]
    var renderedVideoFileName: String?
    var customAudioFileName: String?
    var customAudioDisplayName: String?
    var isMusicVideoMode: Bool
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        userPrompt: String,
        language: AppLanguage,
        style: CartoonStyle3D,
        aspectRatio: AspectRatioMode,
        musicMood: MusicMood,
        characterSheet: String,
        scenes: [StoryScene],
        renderedVideoFileName: String? = nil,
        customAudioFileName: String? = nil,
        customAudioDisplayName: String? = nil,
        isMusicVideoMode: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.userPrompt = userPrompt
        self.language = language
        self.style = style
        self.aspectRatio = aspectRatio
        self.musicMood = musicMood
        self.characterSheet = characterSheet
        self.scenes = scenes
        self.renderedVideoFileName = renderedVideoFileName
        self.customAudioFileName = customAudioFileName
        self.customAudioDisplayName = customAudioDisplayName
        self.isMusicVideoMode = isMusicVideoMode
        self.createdAt = createdAt
    }
}

struct BotChatMessage: Identifiable, Codable {
    let id: UUID
    let isUser: Bool
    let text: String
    let timestamp: Date
    var linkedProjectID: UUID?

    init(
        id: UUID = UUID(),
        isUser: Bool,
        text: String,
        timestamp: Date = Date(),
        linkedProjectID: UUID? = nil
    ) {
        self.id = id
        self.isUser = isUser
        self.text = text
        self.timestamp = timestamp
        self.linkedProjectID = linkedProjectID
    }
}

// MARK: - Gemini Storyboard JSON Response Schema

struct GeminiStoryboardPayload: Codable {
    let title: String
    let characterSheet: String
    let musicMood: String
    let scenes: [GeminiScenePayload]
}

struct GeminiScenePayload: Codable {
    let title: String
    let narration: String
    let visualPrompt3D: String
    let stockKeywords: String
    let cameraMotion: String
}

// MARK: - AI Idea Brainstormer Models

enum IdeaCategory: String, CaseIterable, Codable, Identifiable {
    case viralTrending = "viral"
    case comedy = "comedy"
    case adventure = "adventure"
    case funFacts = "facts"
    case cuteAnimals = "animals"
    case sciFiAnime = "scifi"
    case kidsFable = "kids"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .viralTrending: return "flame.fill"
        case .comedy: return "face.smiling.inverse"
        case .adventure: return "map.fill"
        case .funFacts: return "lightbulb.fill"
        case .cuteAnimals: return "pawprint.fill"
        case .sciFiAnime: return "sparkles"
        case .kidsFable: return "book.fill"
        }
    }

    func localizedTitle(_ lang: AppLanguage) -> String {
        switch self {
        case .viralTrending:
            switch lang {
            case .indonesian: return "Viral / FYP"
            case .english: return "Viral / Trending"
            case .korean: return "인기 / 쇼츠"
            }
        case .comedy:
            switch lang {
            case .indonesian: return "Komedi Lucu"
            case .english: return "Funny Comedy"
            case .korean: return "코미디"
            }
        case .adventure:
            switch lang {
            case .indonesian: return "Petualangan"
            case .english: return "Adventure"
            case .korean: return "모험"
            }
        case .funFacts:
            switch lang {
            case .indonesian: return "Edukasi / Fakta"
            case .english: return "Fun Facts"
            case .korean: return "재미있는 지식"
            }
        case .cuteAnimals:
            switch lang {
            case .indonesian: return "Hewan Lucu 3D"
            case .english: return "Cute 3D Animals"
            case .korean: return "귀여운 3D 동물"
            }
        case .sciFiAnime:
            switch lang {
            case .indonesian: return "Anime Sci-Fi"
            case .english: return "Sci-Fi Anime"
            case .korean: return "SF 애니"
            }
        case .kidsFable:
            switch lang {
            case .indonesian: return "Dongeng Anak"
            case .english: return "Kids Fable"
            case .korean: return "어린이 동화"
            }
        }
    }

    var promptTopicDescription: String {
        switch self {
        case .viralTrending: return "High-retention viral TikTok/Shorts/Reels 3D cartoon stories with a strong 3-second hook and twist ending"
        case .comedy: return "Hilarious slapstick or relatable comedy 3D cartoon shorts"
        case .adventure: return "Exciting fantasy or space adventure 3D animated mini-movies"
        case .funFacts: return "Mind-blowing educational fun facts explained visually by cute 3D cartoon characters"
        case .cuteAnimals: return "Heartwarming and adorable 3D Pixar-style animal stories (cats, puppies, pandas, capybaras)"
        case .sciFiAnime: return "Cinematic futuristic 3D anime stories with robots, neon cities, and superpowers"
        case .kidsFable: return "Wholesome moral fables and bedtime stories for kids in colorful 3D animation"
        }
    }
}

struct AIVideoIdea: Identifiable, Codable {
    let id: UUID
    let title: String
    let hook: String
    let fullPrompt: String
    let suggestedStyleRaw: String

    init(
        id: UUID = UUID(),
        title: String,
        hook: String,
        fullPrompt: String,
        suggestedStyleRaw: String = "pixar3d"
    ) {
        self.id = id
        self.title = title
        self.hook = hook
        self.fullPrompt = fullPrompt
        self.suggestedStyleRaw = suggestedStyleRaw
    }

    var suggestedStyle: CartoonStyle3D {
        CartoonStyle3D(rawValue: suggestedStyleRaw) ?? .pixar3D
    }
}

struct GeminiIdeasPayload: Codable {
    let ideas: [GeminiIdeaItem]
}

struct GeminiIdeaItem: Codable {
    let title: String
    let hook: String
    let fullPrompt: String
    let suggestedStyle: String
}

// MARK: - Pipeline Progress

enum PipelinePhase: Equatable {
    case idle
    case planningStoryboard
    case sourcingAssets(current: Int, total: Int)
    case generatingVoices(current: Int, total: Int)
    case composingMusic
    case renderingVideo(progress: Double)
    case completed
    case failed(String)

    var isRunning: Bool {
        switch self {
        case .idle, .completed, .failed: return false
        default: return true
        }
    }
}

// MARK: - Project File Storage Paths

enum AnimebotStorage {
    static var baseDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = docs.appendingPathComponent("AnimebotData", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static var assetsDirectory: URL {
        let dir = baseDirectory.appendingPathComponent("Assets", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static var videosDirectory: URL {
        let dir = baseDirectory.appendingPathComponent("Videos", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static var projectsIndexURL: URL {
        baseDirectory.appendingPathComponent("projects.json")
    }

    static func assetURL(for fileName: String) -> URL {
        assetsDirectory.appendingPathComponent(fileName)
    }

    static func videoURL(for fileName: String) -> URL {
        videosDirectory.appendingPathComponent(fileName)
    }
}
