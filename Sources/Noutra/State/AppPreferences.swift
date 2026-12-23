import Foundation
import Observation

public enum EnginePreference: Hashable, Identifiable, Sendable {
    case local(LocalModel)
    case appleOnly
    case custom(path: String)

    static let recommended = EnginePreference.local(.gemma4E4B)

    public var id: String {
        switch self {
        case .local(let model): return model.rawValue
        case .appleOnly: return "appleOnly"
        case .custom(let path): return "custom:" + path
        }
    }

    public var displayName: String {
        switch self {
        case .local(let model): return model.displayName
        case .appleOnly: return "Apple Intelligence"
        case .custom(let path): return URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
        }
    }

    var localModel: LocalModel? {
        guard case .local(let model) = self else { return nil }
        return model
    }

    public var shortTitle: String {
        self == .appleOnly ? "Apple LLM" : displayName
    }
}

@MainActor
@Observable
public final class AppPreferences {
    public static let shared = AppPreferences()

    // Keep the original keys so upgrades retain settings and shortcuts.
    private enum Keys {
        static let defaultLanguageCode = "presto.defaultLanguageCode"
        static let recentLanguageCodes = "presto.recentLanguageCodes"
        static let quickTranslateShortcut = "presto.quickTranslateShortcut"
        static let pickerTranslateShortcut = "presto.pickerTranslateShortcut"
        static let enginePreference = "presto.enginePreference"
        static let fallbackEngine = "presto.fallbackEngine"
        static let customModelPath = "presto.customModelPath"
        static let customModelPaths = "presto.customModelPaths"
        static let showMenuBarIcon = "presto.showMenuBarIcon"
        static let didOfferLaunchAtLogin = "presto.didOfferLaunchAtLogin"
        static let preserveMixedLanguages = "presto.preserveMixedLanguages"
        static let customInstructions = "presto.customInstructions"
    }

    private let defaults: UserDefaults

    public var defaultLanguageCode: String {
        didSet {
            defaults.set(defaultLanguageCode, forKey: Keys.defaultLanguageCode)
        }
    }

    public var recentLanguageCodes: [String] {
        didSet {
            defaults.set(recentLanguageCodes, forKey: Keys.recentLanguageCodes)
        }
    }

    public var quickTranslateShortcut: KeyShortcut {
        didSet {
            saveCodable(quickTranslateShortcut, forKey: Keys.quickTranslateShortcut)
            onShortcutsChanged?()
        }
    }

    public var pickerTranslateShortcut: KeyShortcut {
        didSet {
            saveCodable(pickerTranslateShortcut, forKey: Keys.pickerTranslateShortcut)
            onShortcutsChanged?()
        }
    }

    public var enginePreference: EnginePreference {
        didSet {
            defaults.set(enginePreference.id, forKey: Keys.enginePreference)
            if fallbackEngine == enginePreference {
                fallbackEngine = nil
            }
        }
    }

    /// Optional model used only when the selected engine isn't ready. `nil` means none.
    public var fallbackEngine: EnginePreference? {
        didSet {
            if let fallbackEngine {
                defaults.set(fallbackEngine.id, forKey: Keys.fallbackEngine)
            } else {
                defaults.removeObject(forKey: Keys.fallbackEngine)
            }
        }
    }

    public private(set) var customModelPaths: [String] {
        didSet { defaults.set(customModelPaths, forKey: Keys.customModelPaths) }
    }

    func addCustomModels(_ urls: [URL]) {
        var seen = Set(customModelPaths.map { URL(fileURLWithPath: $0).resolvingSymlinksInPath().path })
        let newPaths = urls.compactMap { url -> String? in
            let path = url.standardizedFileURL.resolvingSymlinksInPath().path
            return seen.insert(path).inserted ? path : nil
        }
        customModelPaths.append(contentsOf: newPaths)
    }

    func removeCustomModel(path: String) {
        let removed = EnginePreference.custom(path: path)
        if enginePreference == removed {
            enginePreference = fallbackEngine ?? .recommended
        }
        if fallbackEngine == removed {
            fallbackEngine = nil
        }
        customModelPaths.removeAll { $0 == path }
    }

    /// Off by default: Noutra runs in the background and settings open when you launch the app.
    public var showMenuBarIcon: Bool {
        didSet {
            defaults.set(showMenuBarIcon, forKey: Keys.showMenuBarIcon)
        }
    }

    /// Set once Noutra has turned on launch at login for the first time, so it never re-enables it after you turn it off.
    public var didOfferLaunchAtLogin: Bool {
        didSet {
            defaults.set(didOfferLaunchAtLogin, forKey: Keys.didOfferLaunchAtLogin)
        }
    }

    public var preserveMixedLanguages: Bool {
        didSet {
            defaults.set(preserveMixedLanguages, forKey: Keys.preserveMixedLanguages)
        }
    }

    public var customInstructions: String {
        didSet {
            defaults.set(customInstructions, forKey: Keys.customInstructions)
        }
    }

    public var onShortcutsChanged: (() -> Void)?

    public var defaultLanguage: Language {
        get { Language.find(code: defaultLanguageCode) }
        set { defaultLanguageCode = newValue.code }
    }

    public var recentLanguages: [Language] {
        recentLanguageCodes.compactMap { code in
            Language.catalog.first { $0.code == code }
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.defaultLanguageCode = defaults.string(forKey: Keys.defaultLanguageCode) ?? Language.defaultLanguage.code
        self.recentLanguageCodes = defaults.stringArray(forKey: Keys.recentLanguageCodes) ?? ["en", "pt-BR", "es", "fr", "de"]
        self.quickTranslateShortcut = Self.loadCodable(KeyShortcut.self, from: defaults, key: Keys.quickTranslateShortcut)
            ?? .defaultQuickTranslate
        self.pickerTranslateShortcut = Self.loadCodable(KeyShortcut.self, from: defaults, key: Keys.pickerTranslateShortcut)
            ?? .defaultLanguagePicker
        let legacyPath = defaults.string(forKey: Keys.customModelPath).flatMap { $0.isEmpty ? nil : $0 }
        let paths = defaults.stringArray(forKey: Keys.customModelPaths) ?? legacyPath.map { [$0] } ?? []
        self.customModelPaths = paths
        let rawEngine = defaults.string(forKey: Keys.enginePreference)
        let engine: EnginePreference
        if let legacyPath, ["custom", "auto", "llamaCppOnly"].contains(rawEngine ?? "") {
            engine = .custom(path: legacyPath)
        } else {
            engine = Self.parseEngine(rawEngine, paths: paths) ?? .recommended
        }
        self.enginePreference = engine
        let fallback = Self.parseEngine(defaults.string(forKey: Keys.fallbackEngine), paths: paths)
        self.fallbackEngine = fallback == engine ? nil : fallback
        if legacyPath != nil {
            defaults.set(paths, forKey: Keys.customModelPaths)
            defaults.set(engine.id, forKey: Keys.enginePreference)
            defaults.removeObject(forKey: Keys.customModelPath)
        }
        self.showMenuBarIcon = defaults.bool(forKey: Keys.showMenuBarIcon)
        self.didOfferLaunchAtLogin = defaults.bool(forKey: Keys.didOfferLaunchAtLogin)
        self.preserveMixedLanguages = defaults.object(forKey: Keys.preserveMixedLanguages) as? Bool ?? true
        self.customInstructions = defaults.string(forKey: Keys.customInstructions) ?? ""
    }

    public func recordLanguageUse(_ language: Language) {
        var updated = recentLanguageCodes.filter { $0 != language.code }
        updated.insert(language.code, at: 0)
        if updated.count > 6 {
            updated = Array(updated.prefix(6))
        }
        recentLanguageCodes = updated
    }

    public func resetShortcutsToDefaults() {
        quickTranslateShortcut = .defaultQuickTranslate
        pickerTranslateShortcut = .defaultLanguagePicker
    }

    private static func parseEngine(_ raw: String?, paths: [String]) -> EnginePreference? {
        guard let raw else { return nil }
        switch raw {
        case "auto", "hyMT": return .local(.hyMT2)
        case "llamaCppOnly", "qwen": return .local(.qwen35)
        case "translateGemma": return .local(.gemma4E4B)
        case "appleOnly": return .appleOnly
        default:
            if let model = LocalModel(rawValue: raw) { return .local(model) }
            return paths.map { EnginePreference.custom(path: $0) }.first { $0.id == raw }
        }
    }

    private func saveCodable<T: Encodable>(_ value: T, forKey key: String) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    private static func loadCodable<T: Decodable>(_ type: T.Type, from defaults: UserDefaults, key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
