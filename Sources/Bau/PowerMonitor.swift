import Foundation
import IOKit.ps

/// Diz se o Mac está na tomada e avisa quando isso muda. O aviso vem do macOS.
final class PowerMonitor {
    private var source: CFRunLoopSource?
    private let changed: () -> Void

    init(_ changed: @escaping () -> Void) {
        self.changed = changed
        let context = Unmanaged.passUnretained(self).toOpaque()
        source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let monitor = Unmanaged<PowerMonitor>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { monitor.changed() }
        }, context)?.takeRetainedValue()
        if let source { CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode) }
    }

    static var isOnPower: Bool {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let kind = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() else { return true }
        return kind as String == kIOPSACPowerValue
    }

    /// Vive o tempo todo do app; se um dia for trocado, sai do run loop antes.
    func stop() {
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .defaultMode) }
        source = nil
    }
}
