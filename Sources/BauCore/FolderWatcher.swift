import CoreServices
import Foundation

/// Avisa quando algo muda nas pastas, com 20 s de folga para juntar mudanças. Também vem do macOS, sem conferir de tempos em tempos.
public final class FolderWatcher: @unchecked Sendable {
    private let changed: @Sendable () -> Void
    private var stream: FSEventStreamRef?

    public init?(_ folders: [String], changed: @escaping @Sendable () -> Void) {
        guard !folders.isEmpty else { return nil }
        self.changed = changed
        var context = FSEventStreamContext()
        context.info = Unmanaged.passUnretained(self).toOpaque()
        let callback: FSEventStreamCallback = { _, info, _, _, _, _ in
            guard let info else { return }
            Unmanaged<FolderWatcher>.fromOpaque(info).takeUnretainedValue().changed()
        }
        stream = FSEventStreamCreate(
            nil, callback, &context, folders as CFArray, FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 20,
            FSEventStreamCreateFlags(kFSEventStreamCreateFlagIgnoreSelf)
        )
        guard let stream else { return nil }
        FSEventStreamSetDispatchQueue(stream, .global(qos: .utility))
        FSEventStreamStart(stream)
    }

    deinit {
        guard let stream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
    }
}
