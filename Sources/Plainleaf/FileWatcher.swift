import Foundation
import CoreServices

/// FSEvents delivers coalesced path changes on the main queue. No polling.
final class FileWatcher {
    private var stream: FSEventStreamRef?
    private var paths: [String] = []
    var isRunning: Bool { stream != nil }
    private let onChange: () -> Void
    init(onChange: @escaping () -> Void) { self.onChange = onChange }

    func watch(_ urls: [URL]) {
        let next = Array(Set(urls.map { $0.resolvingSymlinksInPath().path })).sorted()
        guard next != paths else { return }
        stop()
        guard !next.isEmpty else { return }
        var context = FSEventStreamContext(version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil)
        let flags = FSEventStreamCreateFlags(kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagWatchRoot | kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagNoDefer)
        guard let created = FSEventStreamCreate(nil, { _, info, _, _, _, _ in
            guard let info else { return }
            Unmanaged<FileWatcher>.fromOpaque(info).takeUnretainedValue().onChange()
        }, &context, next as CFArray, FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 0.4, flags) else { return }
        FSEventStreamSetDispatchQueue(created, .main)
        if FSEventStreamStart(created) {
            stream = created
            paths = next
        } else {
            FSEventStreamInvalidate(created)
            FSEventStreamRelease(created)
        }
    }
    func stop() {
        if let stream {
            FSEventStreamStop(stream)
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
        }
        stream = nil
        paths = []
    }
    deinit { stop() }
}
