import BarraKit
import SwiftUI

struct SettingsView: View {
    let engine: Engine
    @State private var usesPhotos: Bool
    @State private var includesScreenshots: Bool
    @State private var folders: [String]
    @State private var onlyOnPower: Bool
    @State private var opensAtLogin = LoginItem.isEnabled

    init(engine: Engine) {
        self.engine = engine
        _usesPhotos = State(initialValue: engine.settings.usesPhotos)
        _includesScreenshots = State(initialValue: engine.settings.includesScreenshots)
        _folders = State(initialValue: engine.settings.folders)
        _onlyOnPower = State(initialValue: engine.settings.onlyOnPower)
    }

    var body: some View {
        Form {
            Section("O que guardar") {
                Toggle("App Fotos", isOn: $usesPhotos)
                Toggle("Incluir capturas de tela", isOn: $includesScreenshots).disabled(!usesPhotos)
                ForEach(folders, id: \.self, content: row)
                Button("Adicionar pasta…", action: addFolders).buttonStyle(.glass)
            }
            Section("Quando") {
                Toggle("Enviar só na tomada", isOn: $onlyOnPower)
                Toggle("Abrir no login", isOn: $opensAtLogin)
            }
            Section {
                LabeledContent("Galeria", value: engine.key == nil ? "Fora da conta" : "Conectada ao Home PC")
                if engine.refused > 0 {
                    LabeledContent("Formatos que a galeria não aceita", value: engine.refused.formatted())
                }
                Button("Sair da conta") { engine.logout() }.buttonStyle(.glass).disabled(engine.key == nil)
            }
        }
        .formStyle(.grouped)
        .frame(width: 420, height: 460)
        .onChange(of: usesPhotos) { save() }
        .onChange(of: includesScreenshots) { save() }
        .onChange(of: folders) { save() }
        .onChange(of: onlyOnPower) { save() }
        .onChange(of: opensAtLogin) { LoginItem.set(opensAtLogin) }
    }

    private func row(_ folder: String) -> some View {
        HStack {
            Label((folder as NSString).abbreviatingWithTildeInPath, systemImage: "folder").lineLimit(1).truncationMode(.middle)
            Spacer()
            Button("Parar de guardar esta pasta", systemImage: "minus.circle") { folders.removeAll { $0 == folder } }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
        }
    }

    private func addFolders() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = true
        panel.prompt = "Guardar"
        guard panel.runModal() == .OK else { return }
        let new = panel.urls.map { $0.path }.filter { !folders.contains($0) }
        folders += new
    }

    private func save() {
        engine.settings.usesPhotos = usesPhotos
        engine.settings.includesScreenshots = includesScreenshots
        engine.settings.folders = folders
        engine.settings.onlyOnPower = onlyOnPower
        engine.settingsChanged()
    }
}
