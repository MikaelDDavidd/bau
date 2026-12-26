#if DEBUG
import AppKit
import SwiftUI

/// Só na versão de desenvolvimento: `Bau --vitrine` mostra as telas atrás das outras janelas, para fotografar sem roubar o foco.
final class Showcase {
    private var windows: [NSWindow] = []

    func show(_ engine: Engine) {
        let panel = PanelView(engine: engine, actions: PanelActions())
        add("painel", panel)
        add("limpar", CleanView(model: CleanModel(engine: engine)) {})
        add("ajustes", SettingsView(engine: engine))
        let visitor = Engine()
        add("entrar", PanelView(engine: visitor, actions: PanelActions()))
    }

    private func add(_ name: String, _ view: some View) {
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.title = name
        window.styleMask = [.titled, .closable]
        window.setFrameOrigin(NSPoint(x: 0, y: 60))
        window.orderBack(nil)
        windows.append(window)
    }
}
#endif
