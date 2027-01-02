import Foundation
import Security

// MARK: - Secure Keychain & Preferences Store

final class KeychainStore {
    static let shared = KeychainStore()
    private let service = "com.animebot.studio3d.keys"

    private init() {}

    func save(_ value: String, forKey key: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = trimmed.data(using: .utf8) else { return }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)

        if trimmed.isEmpty { return }

        var newItem = query
        newItem[kSecValueData as String] = data
        newItem[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(newItem as CFDictionary, nil)
    }

    func load(forKey key: String) -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let str = String(data: data, encoding: .utf8) else {
            return ""
        }
        return str
    }

    // Well-known keys
    static let geminiKeyName = "gemini_api_key"
    static let pixabayKeyName = "pixabay_api_key"
}

// MARK: - User Preferences Wrapper

struct AnimebotSettings: Codable {
    var uiLanguage: AppLanguage = .indonesian
    var videoLanguage: AppLanguage = .indonesian
    var geminiModel: String = "gemini-3.8-flash"
    var assetSourceMode: AssetSourceMode = .auto3DHybrid
    var voiceEngineMode: VoiceEngineMode = .autoGeminiWithIOSFallback
    var enableSubtitles: Bool = true
    var enableBGM: Bool = true
    var enableWatermark: Bool = false

    private static let defaultsKey = "animebot_settings_v1"

    static func load() -> AnimebotSettings {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
              var decoded = try? JSONDecoder().decode(AnimebotSettings.self, from: data) else {
            return AnimebotSettings()
        }
        // Auto-migrate retired or legacy defaults to Gemini 3.8 Flash
        let legacyModels: Set<String> = ["gemini-2.0-flash", "gemini-2.5-flash", "gemini-2.5-pro"]
        if legacyModels.contains(decoded.geminiModel) {
            decoded.geminiModel = "gemini-3.8-flash"
            decoded.save()
        }
        return decoded
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        }
    }
}
