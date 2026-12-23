import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Model list used in Noutra settings: one row per engine, each with its own download action.
struct ModelSelectionSection: View {
    @Bindable private var preferences = AppPreferences.shared
    private let modelManager = ModelManager.shared
    private let coordinator = TranslationCoordinator.shared

    private var engines: [EnginePreference] {
        var result: [EnginePreference] = [.recommended, .appleOnly]
        for model in LocalModel.allCases {
            let engine = EnginePreference.local(model)
            if engine != .recommended,
               preferences.enginePreference == engine || preferences.fallbackEngine == engine
                || modelManager.downloadingModel == model || modelManager.isReady(engine) {
                result.append(engine)
            }
        }
        return result + preferences.customModelPaths.map { .custom(path: $0) }
    }

    var body: some View {
        let visible = engines
        let otherModels = LocalModel.allCases.filter { !visible.contains(.local($0)) }
        Section("Translation Model") {
            VStack(spacing: 0) {
                ForEach(visible) { engine in
                    if engine != visible.first {
                        Divider().padding(.leading, 26)
                    }
                    row(for: engine)
                }
            }

            HStack {
                Button(action: chooseCustomModels) {
                    Label("Add Model…", systemImage: "plus")
                }
                .help("Choose one or more local GGUF files")
                Spacer()
                if !otherModels.isEmpty {
                    Menu("Other Downloads") {
                        ForEach(otherModels) { model in
                            Button("Download \(model.displayName) (\(model.sizeLabel))") {
                                Task { try? await modelManager.download(model) }
                            }
                        }
                    }
                    .fixedSize()
                    .disabled(modelManager.isDownloading)
                }
            }
            .controlSize(.small)

            Picker("Fallback", selection: $preferences.fallbackEngine) {
                Text("None").tag(Optional<EnginePreference>.none)
                ForEach(visible.filter { $0 != preferences.enginePreference }) { engine in
                    Text(fallbackLabel(engine)).tag(Optional(engine))
                }
            }

            Text("Noutra switches to the fallback only when the selected model isn't ready. Added files stay in their original location.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if let error = modelManager.downloadError {
                Text(error)
                    .font(.system(size: 11))
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func row(for engine: EnginePreference) -> some View {
        let selected = preferences.enginePreference == engine
        return HStack(alignment: .top, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 14))
                    .foregroundStyle(selected ? Color.accentColor : Color.secondary)
                    .padding(.top, 1)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(engine.displayName)
                            .font(.system(size: 13, weight: .medium))
                            .lineLimit(1)
                            .truncationMode(.middle)
                        if engine == .recommended {
                            Text("Recommended")
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(Color.accentColor)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Color.accentColor.opacity(0.12), in: Capsule())
                        }
                    }
                    Text(subtitle(for: engine))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .truncationMode(.middle)
                }

                Spacer(minLength: 8)
            }
            .contentShape(Rectangle())
            .onTapGesture { preferences.enginePreference = engine }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { preferences.enginePreference = engine }

            trailing(for: engine)
                .padding(.top, 1)
        }
        .padding(.vertical, 7)
    }

    private func subtitle(for engine: EnginePreference) -> String {
        switch engine {
        case .local(let model):
            return "\(model.summary) · \(model.sizeLabel)"
        case .appleOnly:
            let status = coordinator.appleBackend.availabilityStatus()
            return status.isAvailable ? "On-device · no download" : status.statusDescription
        case .custom(let path):
            return (path as NSString).abbreviatingWithTildeInPath
        }
    }

    @ViewBuilder
    private func trailing(for engine: EnginePreference) -> some View {
        switch engine {
        case .appleOnly:
            statusTag(available: coordinator.appleBackend.availabilityStatus().isAvailable)
        case .custom(let path):
            HStack(spacing: 8) {
                if modelManager.isReady(engine) {
                    readyTag
                } else {
                    Text("Unavailable").font(.caption).foregroundStyle(.orange)
                }
                Button {
                    preferences.removeCustomModel(path: path)
                } label: {
                    Image(systemName: "minus.circle")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Remove \(engine.displayName) from Noutra")
                .help("Remove from Noutra and keep the file on disk")
            }
        case .local(let model):
            if modelManager.isDownloading, modelManager.downloadingModel == model {
                HStack(spacing: 6) {
                    ProgressView(value: modelManager.downloadProgress)
                        .frame(width: 64)
                    Button("Cancel") { modelManager.cancelDownload() }
                        .controlSize(.small)
                }
            } else if modelManager.resolvedURL(for: model) != nil {
                readyTag
            } else {
                Button("Download") {
                    Task { try? await modelManager.download(model) }
                }
                .controlSize(.small)
                .disabled(modelManager.isDownloading)
            }
        }
    }

    private func statusTag(available: Bool) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(available ? Color.green : Color.orange)
                .frame(width: 7, height: 7)
            Text(available ? "Available" : "Unavailable")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
    }

    private var readyTag: some View {
        Text("Ready")
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
    }

    private func fallbackLabel(_ engine: EnginePreference) -> String {
        if case .custom(let path) = engine,
           preferences.customModelPaths.filter({ EnginePreference.custom(path: $0).displayName == engine.displayName }).count > 1 {
            return (path as NSString).abbreviatingWithTildeInPath
        }
        return engine.displayName
    }

    private func chooseCustomModels() {
        let panel = NSOpenPanel()
        panel.title = "Add GGUF Models"
        panel.prompt = "Add"
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        if let ggufType = UTType(filenameExtension: "gguf") {
            panel.allowedContentTypes = [ggufType]
        }
        guard panel.runModal() == .OK else { return }

        let invalid = panel.urls.filter { !modelManager.isGGUFFile($0) }
        let installed = LocalModel.allCases.compactMap { modelManager.resolvedURL(for: $0)?.resolvingSymlinksInPath().path }
        preferences.addCustomModels(panel.urls.filter {
            !invalid.contains($0) && !installed.contains($0.resolvingSymlinksInPath().path)
        })
        modelManager.refreshState()
        if !invalid.isEmpty {
            let alert = NSAlert()
            alert.messageText = "Couldn’t add these files"
            alert.informativeText = "Choose readable GGUF models. These files were skipped:\n" +
                invalid.map(\.lastPathComponent).joined(separator: "\n")
            alert.runModal()
        }
    }
}
