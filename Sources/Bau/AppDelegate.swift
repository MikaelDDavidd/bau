import AppKit
import BarraKit
import BauCore
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate, NSWindowDelegate {
    private let engine = Engine()
    private var statusItem: NSStatusItem?
    private var icon: BarIcon?
    private let popover = NSPopover()
    private var windows: [String: NSWindow] = [:]
    #if DEBUG
    private let showcase = Showcase()
    #endif

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = BarPlacement.statusItem(length: NSStatusItem.squareLength, name: "Bau", fromRight: 280)
        item.button?.target = self
        item.button?.action = #selector(togglePanel)
        statusItem = item
        popover.behavior = .transient
        popover.delegate = self
        acceptDrops()
        engine.onChange = { [weak self] in self?.refreshIcon() }
        refreshIcon()
        engine.start()
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(macWoke), name: NSWorkspace.didWakeNotification, object: nil
        )
        #if DEBUG
        if CommandLine.arguments.contains("--vitrine") {
            showcase.show(engine)
            if CommandLine.arguments.contains("--enviar") { engine.begin() }
            return
        }
        #endif
        // `open -a Baú --args --abrir` mostra o painel sem clicar (usado para conferir a tela).
        if engine.key == nil || CommandLine.arguments.contains("--abrir") {
            perform(#selector(togglePanel), with: nil, afterDelay: 1)
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !popover.isShown { togglePanel() }
        return false
    }

    @objc private func macWoke() { engine.sync(after: 30) }

    private func refreshIcon() {
        let next = BarIcon(engine.state)
        guard next != icon, let button = statusItem?.button else { return }
        icon = next
        button.image = next.image()
        button.toolTip = next.label
        button.setAccessibilityLabel("Baú. \(next.label)")
    }

    // MARK: painel

    @objc private func togglePanel() {
        guard let button = statusItem?.button else { return }
        if popover.isShown { return popover.performClose(nil) }
        // Tamanho fixado antes de abrir: se o SwiftUI informa depois, o popover cresce para cima e sai da tela.
        let content = NSHostingController(rootView: PanelView(engine: engine, actions: actions))
        content.sizingOptions = []
        content.view.setFrameSize(PanelView.size)
        popover.contentViewController = content
        popover.contentSize = PanelView.size
        NSApplication.shared.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        content.view.window?.makeKey()
    }

    func popoverDidClose(_ notification: Notification) { popover.contentViewController = nil }

    private var actions: PanelActions {
        PanelActions(
            openClean: { [weak self] in self?.showClean() },
            openSettings: { [weak self] in self?.showSettings() },
            chooseFiles: { [weak self] in self?.chooseFiles() },
            openGallery: { [weak self] in self?.openGallery() }
        )
    }

    private func openGallery() {
        guard let url = URL(string: "http://localhost:8787/#fotos") else { return }
        popover.performClose(nil)
        NSWorkspace.shared.open(url)
    }

    private func chooseFiles() {
        popover.performClose(nil)
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.prompt = "Enviar"
        if panel.runModal() == .OK { engine.send(dropped: panel.urls) }
    }

    // MARK: janelas

    private func showSettings() { show("Ajustes do Baú", SettingsView(engine: engine)) }

    private func showClean() {
        let title = "Limpar do Mac"
        show(title, CleanView(model: CleanModel(engine: engine)) { [weak self] in self?.windows[title]?.close() })
    }

    /// Criada ao abrir e solta ao fechar, para o app parado continuar leve.
    private func show(_ title: String, _ view: some View) {
        popover.performClose(nil)
        if windows[title] == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: view))
            window.title = title
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.level = .floating
            window.delegate = self
            window.center()
            windows[title] = window
        }
        NSApplication.shared.activate()
        windows[title]?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        windows = windows.filter { $0.value !== window }
    }
}

// MARK: arrastar para o ícone

extension AppDelegate: NSDraggingDestination {
    private func acceptDrops() {
        statusItem?.button?.window?.registerForDraggedTypes([.fileURL])
        statusItem?.button?.window?.delegate = self
    }

    func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation { engine.key == nil ? [] : .copy }

    func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        let options: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]
        guard let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: options) as? [URL], !urls.isEmpty
        else { return false }
        engine.send(dropped: urls)
        return true
    }
}
