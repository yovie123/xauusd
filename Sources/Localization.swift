import Foundation

// MARK: - Multilingual Localization Helper (Indonesian, English, Korean)

struct L10n {
    let lang: AppLanguage

    // Tab Titles
    var tabBot: String {
        switch lang {
        case .indonesian: return "Bot AI"
        case .english: return "AI Bot"
        case .korean: return "AI 봇"
        }
    }

    var tabStudio: String {
        switch lang {
        case .indonesian: return "Studio 3D"
        case .english: return "3D Studio"
        case .korean: return "3D 스튜디오"
        }
    }

    var tabGallery: String {
        switch lang {
        case .indonesian: return "Galeri"
        case .english: return "Gallery"
        case .korean: return "갤러리"
        }
    }

    var tabSettings: String {
        switch lang {
        case .indonesian: return "Pengaturan"
        case .english: return "Settings"
        case .korean: return "설정"
        }
    }

    // Bot View
    var botSubtitle: String {
        switch lang {
        case .indonesian: return "Bot Animasi Kartun 3D Otomatis"
        case .english: return "Autonomous 3D Cartoon Video Bot"
        case .korean: return "자동 3D 만화 애니메이션 봇"
        }
    }

    var welcomeMessage: String {
        switch lang {
        case .indonesian:
            return "Halo! Saya Animebot 3D. Kirim ide cerita kartun kamu, nanti saya otomatis buat skrip, cari & gambar aset 3D, isi suara, tambah musik, dan render video langsung di iPhone kamu!"
        case .english:
            return "Hi! I'm Animebot 3D. Send me your cartoon video idea and I'll automatically write the script, source & generate 3D visuals, record dubbing, mix music, and render the video right on your iPhone!"
        case .korean:
            return "안녕하세요! Animebot 3D입니다. 원하는 만화 아이디어를 입력하면 대본 작성, 3D 이미지 생성 및 소재 검색, 더빙, 배경음악, 영상 렌더링까지 아이폰에서 자동으로 완성해 드립니다!"
        }
    }

    var promptPlaceholder: String {
        switch lang {
        case .indonesian: return "Perintah bot / tempel lirik lagu (misal: lagu Indo -> kartun Korea)..."
        case .english: return "Command bot or paste song lyrics (e.g. Indonesian song -> Korean 3D MV)..."
        case .korean: return "명령 또는 노래 가사 입력 (예: 인도네시아 노래 -> 한국어 3D 만화)..."
        }
    }

    var importSongButton: String {
        switch lang {
        case .indonesian: return "Pilih Lagu (MP3/M4A)"
        case .english: return "Import Song (MP3/M4A)"
        case .korean: return "노래 파일 선택 (MP3/M4A)"
        }
    }

    var songModeNotice: String {
        switch lang {
        case .indonesian: return "Mode MV Lagu: Tempel lirik/judul lagu Indo (atau import MP3) + pilih bahasa output 🇰🇷 KR / 🇺🇸 EN / 🇮🇩 ID!"
        case .english: return "Song MV Mode: Paste any song lyrics/title (or import MP3) + pick target language 🇰🇷 KR / 🇺🇸 EN / 🇮🇩 ID!"
        case .korean: return "노래 MV 모드: 노래 가사/제목을 입력(또는 MP3 불러오기)하고 원하는 출력 언어(KR/EN/ID)를 선택하세요!"
        }
    }

    var quickIdeasTitle: String {
        switch lang {
        case .indonesian: return "Ide Cepat 1-Klik:"
        case .english: return "Quick 1-Tap Ideas:"
        case .korean: return "빠른 아이디어:"
        }
    }

    var askAIIdeasButton: String {
        switch lang {
        case .indonesian: return "Minta Ide dari AI"
        case .english: return "Get AI Ideas"
        case .korean: return "AI 아이디어 추천"
        }
    }

    var refreshIdeasButton: String {
        switch lang {
        case .indonesian: return "Acak Ide Baru"
        case .english: return "New Ideas"
        case .korean: return "새 아이디어"
        }
    }

    var aiIdeasHeader: String {
        switch lang {
        case .indonesian: return "Rekomendasi Ide 3D dari Gemini AI"
        case .english: return "Gemini AI 3D Video Ideas"
        case .korean: return "Gemini AI 3D 영상 아이디어"
        }
    }

    var generatingIdeasText: String {
        switch lang {
        case .indonesian: return "Gemini sedang mencari ide kartun 3D viral..."
        case .english: return "Gemini is brainstorming viral 3D cartoon ideas..."
        case .korean: return "Gemini가 인기 3D 만화 아이디어를 구상 중..."
        }
    }

    var usePromptButton: String {
        switch lang {
        case .indonesian: return "Pakai Teks"
        case .english: return "Use Prompt"
        case .korean: return "프롬프트 사용"
        }
    }

    var makeNowButton: String {
        switch lang {
        case .indonesian: return "Langsung Buat!"
        case .english: return "Make Now!"
        case .korean: return "바로 만들기!"
        }
    }

    var quickIdeas: [String] {
        switch lang {
        case .indonesian:
            return [
                "Kartun 3D kucing astronot lucu menemukan planet es krim di luar angkasa",
                "Animasi 3D anak pemberani berteman dengan robot kecil penjaga hutan",
                "Kisah 3D naga bayi belajar terbang di atas kota neon masa depan"
            ]
        case .english:
            return [
                "Cute 3D cartoon astronaut cat discovering an ice cream planet in space",
                "Heartwarming 3D animation of a brave kid befriending a tiny forest robot",
                "3D anime short about a baby dragon learning to fly over a neon city"
            ]
        case .korean:
            return [
                "우주에서 아이스크림 행성을 발견한 귀여운 3D 우주비행사 고양이 만화",
                "숲을 지키는 꼬마 로봇과 친구가 된 용감한 아이의 3D 애니메이션",
                "미래 네온 도시 위를 날기 위해 연습하는 아기 드래곤의 3D 만화"
            ]
        }
    }

    var scenesLabel: String {
        switch lang {
        case .indonesian: return "Adegan"
        case .english: return "Scenes"
        case .korean: return "장면 수"
        }
    }

    var autoRenderLabel: String {
        switch lang {
        case .indonesian: return "Langsung Render Video"
        case .english: return "Auto Render Video"
        case .korean: return "자동 영상 렌더링"
        }
    }

    var createVideoButton: String {
        switch lang {
        case .indonesian: return "Buat Video 3D"
        case .english: return "Create 3D Video"
        case .korean: return "3D 영상 만들기"
        }
    }

    var missingKeyBanner: String {
        switch lang {
        case .indonesian: return "Gemini API Key belum diisi. Ketuk untuk ambil gratis di AI Studio (1 menit)."
        case .english: return "Gemini API Key not set. Tap to get a free key from AI Studio (1 min)."
        case .korean: return "Gemini API 키가 설정되지 않았습니다. 탭하여 AI Studio에서 무료 키를 발급받으세요."
        }
    }

    // Pipeline Status
    func pipelineStatus(_ phase: PipelinePhase) -> String {
        switch phase {
        case .idle:
            return ""
        case .planningStoryboard:
            switch lang {
            case .indonesian: return "Gemini sedang merancang cerita & karakter 3D..."
            case .english: return "Gemini is designing the 3D story & character sheet..."
            case .korean: return "Gemini가 3D 스토리와 캐릭터를 기획 중..."
            }
        case .sourcingAssets(let c, let t):
            switch lang {
            case .indonesian: return "AI mencari & membuat gambar 3D adegan \(c)/\(t)..."
            case .english: return "AI sourcing & generating 3D visual \(c)/\(t)..."
            case .korean: return "AI가 장면 \(c)/\(t)의 3D 소재를 생성/검색 중..."
            }
        case .generatingVoices(let c, let t):
            switch lang {
            case .indonesian: return "Membuat dubbing suara adegan \(c)/\(t)..."
            case .english: return "Recording voiceover for scene \(c)/\(t)..."
            case .korean: return "장면 \(c)/\(t) 음성 더빙 생성 중..."
            }
        case .composingMusic:
            switch lang {
            case .indonesian: return "Menyiapkan musik latar kartun 3D..."
            case .english: return "Composing cartoon background music..."
            case .korean: return "3D 만화 배경음악 준비 중..."
            }
        case .renderingVideo(let p):
            let pct = Int((p * 100).rounded())
            switch lang {
            case .indonesian: return "Merender video HD di chip iPhone (\(pct)%)..."
            case .english: return "Rendering HD video on iPhone chip (\(pct)%)..."
            case .korean: return "아이폰 칩으로 HD 영상 렌더링 중 (\(pct)%)..."
            }
        case .completed:
            switch lang {
            case .indonesian: return "Video kartun 3D selesai dibuat!"
            case .english: return "3D cartoon video is ready!"
            case .korean: return "3D 만화 영상이 완성되었습니다!"
            }
        case .failed(let msg):
            switch lang {
            case .indonesian: return "Gagal: \(msg)"
            case .english: return "Error: \(msg)"
            case .korean: return "오류: \(msg)"
            }
        }
    }

    // Studio View
    var studioEmptyTitle: String {
        switch lang {
        case .indonesian: return "Belum Ada Proyek Aktif"
        case .english: return "No Active Project Yet"
        case .korean: return "진행 중인 프로젝트가 없습니다"
        }
    }

    var studioEmptySubtitle: String {
        switch lang {
        case .indonesian: return "Perintahkan Animebot di tab Bot AI dulu, atau buat storyboard baru agar kamu bisa edit adegan & import gambar dari Gemini Pro."
        case .english: return "Command Animebot in the AI Bot tab first to generate a storyboard, edit scenes, or import 3D visuals from Gemini Pro."
        case .korean: return "먼저 AI 봇 탭에서 스토리를 생성하면 여기서 장면을 편집하거나 Gemini Pro 이미지를 불러올 수 있습니다."
        }
    }

    var copyPrompt3D: String {
        switch lang {
        case .indonesian: return "Salin Prompt 3D (Gemini Pro)"
        case .english: return "Copy 3D Prompt (Gemini Pro)"
        case .korean: return "3D 프롬프트 복사 (Gemini Pro)"
        }
    }

    var importFromPhotos: String {
        switch lang {
        case .indonesian: return "Import Galeri"
        case .english: return "Import Photo/Video"
        case .korean: return "갤러리 불러오기"
        }
    }

    var regenerateAI: String {
        switch lang {
        case .indonesian: return "Buat Ulang AI"
        case .english: return "Regenerate AI"
        case .korean: return "AI 재생성"
        }
    }

    var renderNowButton: String {
        switch lang {
        case .indonesian: return "Render Video Sekarang"
        case .english: return "Render Video Now"
        case .korean: return "지금 영상 렌더링"
        }
    }

    var saveToPhotos: String {
        switch lang {
        case .indonesian: return "Simpan ke Galeri iPhone"
        case .english: return "Save to iPhone Photos"
        case .korean: return "아이폰 사진첩에 저장"
        }
    }

    var savedSuccess: String {
        switch lang {
        case .indonesian: return "Berhasil disimpan ke Galeri Foto iPhone!"
        case .english: return "Saved to your iPhone Photos Library!"
        case .korean: return "아이폰 사진첩에 저장되었습니다!"
        }
    }

    var shareVideo: String {
        switch lang {
        case .indonesian: return "Bagikan"
        case .english: return "Share"
        case .korean: return "공유"
        }
    }

    var characterLockTitle: String {
        switch lang {
        case .indonesian: return "Kunci Konsistensi Karakter 3D"
        case .english: return "3D Character Consistency Bible"
        case .korean: return "3D 캐릭터 일관성 설정"
        }
    }

    // Gallery
    var galleryEmptyTitle: String {
        switch lang {
        case .indonesian: return "Belum Ada Video Tersimpan"
        case .english: return "No Rendered Videos Yet"
        case .korean: return "저장된 영상이 없습니다"
        }
    }

    var galleryEmptySubtitle: String {
        switch lang {
        case .indonesian: return "Video kartun 3D yang sudah selesai dirender akan muncul di sini."
        case .english: return "Finished 3D cartoon videos will appear here for playback and export."
        case .korean: return "완성된 3D 만화 영상이 여기에 표시됩니다."
        }
    }

    // Settings
    var settingsGeminiSection: String {
        switch lang {
        case .indonesian: return "Koneksi Gemini AI"
        case .english: return "Gemini AI Connection"
        case .korean: return "Gemini AI 연결"
        }
    }

    var getGeminiKeyButton: String {
        switch lang {
        case .indonesian: return "Ambil Gemini API Key Gratis (AI Studio)"
        case .english: return "Get Free Gemini API Key (AI Studio)"
        case .korean: return "무료 Gemini API 키 받기 (AI Studio)"
        }
    }

    var geminiKeyHelper: String {
        switch lang {
        case .indonesian: return "Login pakai akun Google Gemini Pro kamu di aistudio.google.com, buat API Key gratis, lalu tempel di atas. Disimpan aman di Keychain iPhone."
        case .english: return "Sign in with your Google account at aistudio.google.com, create a free API key, and paste it above. Stored securely in iPhone Keychain."
        case .korean: return "aistudio.google.com에서 Google 계정으로 로그인해 무료 API 키를 생성한 뒤 위에 붙여넣으세요. 아이폰 키체인에 안전하게 저장됩니다."
        }
    }

    var settingsMediaSection: String {
        switch lang {
        case .indonesian: return "Sumber Bahan & Suara"
        case .english: return "Asset Sourcing & Voice"
        case .korean: return "소재 검색 및 음성"
        }
    }

    var settingsAppSection: String {
        switch lang {
        case .indonesian: return "Bahasa & Tampilan"
        case .english: return "Language & Display"
        case .korean: return "언어 및 화면"
        }
    }

    var subtitlesToggle: String {
        switch lang {
        case .indonesian: return "Tampilkan Subtitle Otomatis"
        case .english: return "Burn-In Auto Subtitles"
        case .korean: return "자동 자막 넣기"
        }
    }

    var bgmToggle: String {
        switch lang {
        case .indonesian: return "Musik Latar Kartun Otomatis"
        case .english: return "Auto Cartoon Background Music"
        case .korean: return "자동 만화 배경음악"
        }
    }

    var watermarkToggle: String {
        switch lang {
        case .indonesian: return "Watermark Kecil Animebot"
        case .english: return "Subtle Animebot Watermark"
        case .korean: return "Animebot 워터마크 표시"
        }
    }

    var saveKeyButton: String {
        switch lang {
        case .indonesian: return "Simpan Kunci"
        case .english: return "Save Keys"
        case .korean: return "키 저장"
        }
    }

    var keysSavedNotice: String {
        switch lang {
        case .indonesian: return "Tersimpan aman di Keychain iPhone"
        case .english: return "Saved securely in iPhone Keychain"
        case .korean: return "아이폰 키체인에 안전하게 저장됨"
        }
    }
}
