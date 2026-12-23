import Foundation
import Testing
@testable import Noutra

@MainActor
struct ModelTests {
    private func withPreferences(_ run: (UserDefaults) throws -> Void) throws {
        let suite = "NoutraTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        try run(defaults)
    }

    @Test func modelDirectorySurvivesRename() throws {
        let support = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: support) }
        let clean = support.appendingPathComponent("Noutra/Models", isDirectory: true)
        let previous = support.appendingPathComponent("Presto/Models", isDirectory: true)
        #expect(ModelManager.modelsDirectory(in: support) == clean)
        try FileManager.default.createDirectory(at: previous, withIntermediateDirectories: true)
        #expect(ModelManager.modelsDirectory(in: support) == previous)
        #expect(!FileManager.default.fileExists(atPath: clean.path))
    }

    @Test func retainPreviousShortcutsAndSettings() throws {
        try withPreferences { defaults in
            let shortcut = KeyShortcut(keyCode: 12, carbonModifiers: 256)
            defaults.set(try JSONEncoder().encode(shortcut), forKey: "presto.quickTranslateShortcut")
            defaults.set("pt-BR", forKey: "presto.defaultLanguageCode")
            defaults.set(true, forKey: "presto.didOfferLaunchAtLogin")
            let preferences = AppPreferences(defaults: defaults)
            #expect(preferences.quickTranslateShortcut == shortcut)
            #expect(preferences.defaultLanguageCode == "pt-BR")
            #expect(preferences.didOfferLaunchAtLogin)
        }
    }

    @Test func initialAndSavedModels() throws {
        try withPreferences { defaults in
            #expect(AppPreferences(defaults: defaults).enginePreference == .local(.gemma4E4B))
            defaults.set("hyMT2", forKey: "presto.enginePreference")
            defaults.set("qwen35", forKey: "presto.fallbackEngine")
            let preferences = AppPreferences(defaults: defaults)
            #expect(preferences.enginePreference == .local(.hyMT2))
            #expect(preferences.fallbackEngine == .local(.qwen35))
        }
    }

    @Test(arguments: ["auto", "custom", "llamaCppOnly"])
    func migrateOnce(engine: String) throws {
        try withPreferences { defaults in
            let path = "/missing/old.gguf"
            defaults.set(engine, forKey: "presto.enginePreference")
            defaults.set(path, forKey: "presto.customModelPath")
            let first = AppPreferences(defaults: defaults)
            #expect(first.enginePreference == .custom(path: path))
            #expect(first.customModelPaths == [path])
            #expect(!ModelManager.shared.isReady(first.enginePreference))
            let second = AppPreferences(defaults: defaults)
            #expect(second.enginePreference == first.enginePreference)
            second.removeCustomModel(path: path)
            let third = AppPreferences(defaults: defaults)
            #expect(third.customModelPaths.isEmpty)
            #expect(third.enginePreference == .recommended)
        }
    }

    @Test func sameNameDifferentFoldersAndFallback() throws {
        try withPreferences { defaults in
            let a = URL(fileURLWithPath: "/a/model.gguf")
            let b = URL(fileURLWithPath: "/b/model.gguf")
            let prefs = AppPreferences(defaults: defaults)
            prefs.addCustomModels([a, b, a])
            #expect(prefs.customModelPaths == [a.path, b.path])
            #expect(prefs.enginePreference == .recommended)
            prefs.enginePreference = .custom(path: a.path)
            prefs.fallbackEngine = .custom(path: b.path)
            let saved = AppPreferences(defaults: defaults)
            #expect(saved.enginePreference == .custom(path: a.path))
            #expect(saved.fallbackEngine == .custom(path: b.path))
            saved.removeCustomModel(path: a.path)
            #expect(saved.enginePreference == .custom(path: b.path))
            #expect(saved.fallbackEngine == nil)
            saved.enginePreference = .appleOnly
            saved.fallbackEngine = .custom(path: b.path)
            saved.removeCustomModel(path: b.path)
            #expect(saved.fallbackEngine == nil)
            #expect(saved.enginePreference == .appleOnly)
        }
    }

    @Test func missingPrimaryUsesCustomFallback() throws {
        try withPreferences { defaults in
            let directory = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString).resolvingSymlinksInPath()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: directory) }
            let a = directory.appendingPathComponent("a.gguf")
            let b = directory.appendingPathComponent("b.gguf")
            try Data("GGUF".utf8).write(to: a)
            try Data("GGUF".utf8).write(to: b)
            let prefs = AppPreferences(defaults: defaults)
            prefs.addCustomModels([a, b])
            prefs.enginePreference = .custom(path: a.path)
            prefs.fallbackEngine = .custom(path: b.path)
            let coordinator = TranslationCoordinator.shared
            #expect(try coordinator.resolveEngine(preferences: prefs) == .local(.custom(path: a.path), a))
            try FileManager.default.removeItem(at: a)
            #expect(try coordinator.resolveEngine(preferences: prefs) == .local(.custom(path: b.path), b))
            prefs.enginePreference = .custom(path: b.path)
            #expect(prefs.fallbackEngine == nil)
        }
    }

    @Test func checkHeaderAndKeepFilesOnRemoval() throws {
        try withPreferences { defaults in
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("\(UUID().uuidString).gguf").resolvingSymlinksInPath()
            defer { try? FileManager.default.removeItem(at: url) }
            let model = EnginePreference.custom(path: url.path)
            try Data("test".utf8).write(to: url)
            #expect(!ModelManager.shared.isReady(model))
            try Data("GGUF".utf8).write(to: url)
            #expect(ModelManager.shared.modelURL(for: model) == url)
            let prefs = AppPreferences(defaults: defaults)
            prefs.addCustomModels([url])
            prefs.removeCustomModel(path: url.path)
            #expect(FileManager.default.fileExists(atPath: url.path))
            try FileManager.default.removeItem(at: url)
            #expect(!ModelManager.shared.isReady(model))
        }
    }
}
