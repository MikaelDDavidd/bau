import BauCore
import SwiftUI

/// O que o painel pode pedir para o app abrir.
struct PanelActions {
    var openClean: () -> Void = {}
    var openSettings: () -> Void = {}
    var chooseFiles: () -> Void = {}
    var openGallery: () -> Void = {}
}

struct PanelView: View {
    static let size = NSSize(width: 320, height: 400)

    let engine: Engine
    let actions: PanelActions

    var body: some View {
        VStack(spacing: 0) {
            if engine.state == .needsLogin {
                LoginView(engine: engine)
            } else {
                StatusView(engine: engine).padding(16)
                ActionBar(engine: engine, actions: actions).padding(.horizontal, 16).padding(.bottom, 14)
                Divider()
                RecentView(items: engine.recent)
            }
            Divider()
            footer.padding(10)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .task { await engine.panelOpened() }
    }

    private var footer: some View {
        HStack {
            if engine.state != .needsLogin {
                Button("Ajustes", systemImage: "gearshape", action: actions.openSettings).labelStyle(.iconOnly).help("Ajustes")
                Button("Abrir galeria", action: actions.openGallery)
            }
            Spacer()
            Button("Sair") { NSApplication.shared.terminate(nil) }
        }
        .buttonStyle(.glass)
    }
}

private struct StatusView: View {
    let engine: Engine

    var body: some View {
        let text = StatusText(engine.state, lastRun: engine.settings.lastRun)
        VStack(alignment: .leading, spacing: 6) {
            Text(text.title).font(.title3.weight(.semibold)).monospacedDigit()
            if case .sending(let progress) = engine.state {
                ProgressView(value: progress.overall)
            } else if engine.state == .scanning {
                ProgressView().progressViewStyle(.linear)
            }
            if !text.detail.isEmpty { Text(text.detail).foregroundStyle(.secondary) }
            if let space = engine.freeSpace {
                Text("\(space.formatted(.byteCount(style: .file))) livres no servidor").foregroundStyle(.secondary)
            }
        }
        .font(.callout)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct ActionBar: View {
    let engine: Engine
    let actions: PanelActions

    var body: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                primary
                Menu {
                    Button("Escolher arquivos para enviar…", systemImage: "plus", action: actions.chooseFiles)
                    if isActive {
                        Divider()
                        Button("Pausar por 1 hora") { engine.pause(until: .now + 3600) }
                        Button("Pausar até eu voltar") { engine.pause(until: .distantFuture) }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .frame(width: 34, height: 24)
                .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 7))
                .accessibilityLabel("Mais")
                Spacer()
                Button("Limpar do Mac…", action: actions.openClean).buttonStyle(.glass)
            }
        }
    }

    private var isActive: Bool { engine.state != .ready && engine.state != .paused }

    @ViewBuilder private var primary: some View {
        switch engine.state {
        case .ready: Button("Começar") { engine.begin() }.buttonStyle(.glassProminent)
        case .paused: Button("Continuar") { engine.begin() }.buttonStyle(.glassProminent)
        case .sending, .scanning: Button("Pausar") { engine.pause(until: .distantFuture) }.buttonStyle(.glass)
        default: Button("Enviar agora") { engine.sync() }.buttonStyle(.glass)
        }
    }
}

private struct RecentView: View {
    let items: [Recent]

    var body: some View {
        if items.isEmpty {
            ContentUnavailableView {
                Label("Nada guardado ainda", systemImage: "photo.stack").font(.headline)
            } description: {
                Text("Arraste fotos ou pastas para o ícone na barra para enviar na hora.").font(.callout)
            }
            .frame(maxHeight: .infinity)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text("Últimas guardadas").font(.callout).foregroundStyle(.secondary)
                ForEach(items) { RecentRow(item: $0) }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
        }
    }
}

private struct RecentRow: View {
    let item: Recent
    @State private var thumbnail: CGImage?

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                if let thumbnail {
                    Image(decorative: thumbnail, scale: 2).resizable().scaledToFill()
                } else {
                    Image(systemName: "photo").foregroundStyle(.tertiary)
                }
            }
            .frame(width: 32, height: 32)
            .clipShape(.rect(cornerRadius: 6))
            Text(item.name).lineLimit(1).truncationMode(.middle)
            Spacer(minLength: 8)
            Text(item.date, format: .relative(presentation: .numeric, unitsStyle: .narrow)).foregroundStyle(.secondary).font(.callout)
        }
        .accessibilityElement(children: .combine)
        .task(id: item.key) { thumbnail = await Thumbnail.load(item.key) }
    }
}
