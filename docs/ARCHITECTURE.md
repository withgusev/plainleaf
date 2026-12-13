# Architecture

## Platform
Swift, SwiftUI, AppKit NSTextView explicitly configured for TextKit 2, Foundation, CoreServices FSEvents, swift-markdown (SPM), Xcode, XCTest. macOS 14 minimum. Swift 5 language mode with modern toolchain to keep the first iteration straightforward. App uses direct user filesystem access (not sandboxed); no network calls during editing.

## Modules
- Workspace model (@MainActor): selected root, file tree, document tabs, recents, active mode, commands. Open buffers retain original disk bytes, dirty state and conflict status.
- FileStore: Foundation directory enumeration, UTF-8 decoding, atomic replacement and optimistic disk checks. Tree does not traverse symlinks. No document content is persisted outside source files yet.
- FileWatcher: FSEvents directory stream, coalesced callbacks; refresh tree and compare open document bytes. Clean buffers reload; dirty buffers retain text and block saves if the source has externally changed or vanished.
- MarkdownRenderer: parse swift-markdown AST, produce attributed native text and attachments. Render only visible preview, with delayed updates for split editing. No HTML/WebKit.
- NativeTextView: AppKit bridge, plain source text, native undo manager and find bar, read-only attributed preview. Stable identity per tab prevents cross-document undo.
- Views: SwiftUI navigation split, tree, tab strip, editor, toolbar, settings and alerts.

## Data safety
Explicit Cmd+S, compare expected original bytes against current disk before atomically replacing. Reload on explicit confirmation when a dirty document has a conflict; save a copy to preserve local work. Optimistic comparison reduces but cannot eliminate races with external writers; future coordinated writes and three-way diff are stage 2. Do not recreate deleted files implicitly.

## Future
RevisionStore is separate from FileStore, with size/age retention and path identity/moves. DiffEngine operates on immutable strings and returns hunks with source offsets. AIProvider returns proposed replacement only, never writes disk; validate captured range before applying. No speculative implementations in stage 1.

## Performance
Defer preview work while typing, restrict monitoring to project/open file parents, avoid blind rescans on timers, keep only open buffers. Measure cold startup, RSS, idle CPU, 1/10 MB files, 10/100 tabs, large trees using Release builds and Instruments (Time Profiler, Allocations, System Trace). Record results in docs/PERFORMANCE.md when measured.
