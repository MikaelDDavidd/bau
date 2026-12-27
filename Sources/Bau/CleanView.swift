import SwiftUI

struct CleanView: View {
    @Bindable var model: CleanModel
    let close: () -> Void
    @State private var isAsking = false

    var body: some View {
        VStack(spacing: 0) {
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            footer.padding(12)
        }
        .frame(width: 440, height: 460)
        .task(id: "\(model.age)\(model.keepsFavorites)") { await model.load() }
        .confirmationDialog("Limpar \(items(model.selected.count)) do Mac?", isPresented: $isAsking) {
            Button("Limpar", role: .destructive) { model.clean() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("O servidor passa a ter a única cópia. Fotos ficam 30 dias em Apagados Recentemente; arquivos vão para o Lixo.")
        }
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .checking:
            ProgressView("Conferindo no servidor antes de limpar")
        case .done(let plan, let skipped):
            ContentUnavailableView {
                Label(plan.isEmpty ? "Nada foi limpo" : "\(items(plan.count)) fora do Mac", systemImage: "checkmark.circle")
            } description: {
                Text(result(bytes: plan.bytes, skipped: skipped))
            }
        case .failed(let message):
            ContentUnavailableView("Limpeza interrompida", systemImage: "exclamationmark.triangle", description: Text(message))
        case .loading, .ready:
            form
        }
    }

    private var form: some View {
        Form {
            Section {
                Picker("O que limpar", selection: $model.age) {
                    ForEach(CleanModel.Age.allCases) { Text($0.rawValue).tag($0) }
                }
                Toggle("Manter as favoritas no Mac", isOn: $model.keepsFavorites)
            } footer: {
                Text("Fotos editadas sempre ficam, porque só o original é enviado.")
            }
            Section("Já guardado no servidor") {
                if model.phase == .loading {
                    ProgressView().controlSize(.small)
                } else if model.groups.isEmpty {
                    Text("Nada para limpar com essa escolha.").foregroundStyle(.secondary)
                }
                ForEach($model.groups) { $group in
                    Toggle(isOn: $group.isOn) {
                        Text(group.id.isEmpty ? "App Fotos" : (group.id as NSString).abbreviatingWithTildeInPath)
                        Text("\(items(group.plan.count)), \(size(group.plan.bytes))")
                    }
                }
            }
            if model.groups.contains(where: { $0.id.isEmpty && $0.isOn }) {
                Section {
                    Label("Com o iCloud Fotos ligado, elas também somem do iPhone e do iCloud.", systemImage: "exclamationmark.triangle")
                }
            }
        }
        .formStyle(.grouped)
    }

    private var footer: some View {
        HStack {
            if model.phase == .ready, !model.selected.isEmpty {
                Text("\(size(model.selected.bytes)) a liberar").foregroundStyle(.secondary).monospacedDigit()
            }
            Spacer()
            switch model.phase {
            case .done, .failed:
                Button("Fechar", action: close).buttonStyle(.glassProminent).keyboardShortcut(.defaultAction)
            case .checking:
                Button("Cancelar") { model.cancel() }.buttonStyle(.glass)
            case .loading, .ready:
                Button("Cancelar", action: close).buttonStyle(.glass).keyboardShortcut(.cancelAction)
                Button("Limpar…", role: .destructive) { isAsking = true }
                    .buttonStyle(.glassProminent)
                    .disabled(model.phase != .ready || model.selected.isEmpty)
            }
        }
    }

    private func result(bytes: Int64, skipped: Int) -> String {
        let freed = "\(size(bytes)) saem de vez quando você esvaziar o Lixo e os Apagados Recentemente."
        guard skipped > 0 else { return freed }
        let kept = "\(items(skipped)) ficaram no Mac, porque não deu para confirmar ou você cancelou."
        return bytes == 0 ? kept : "\(freed) \(kept)"
    }

    private func items(_ count: Int) -> String { count == 1 ? "1 item" : "\(count.formatted()) itens" }
    private func size(_ bytes: Int64) -> String { bytes.formatted(.byteCount(style: .file)) }
}
