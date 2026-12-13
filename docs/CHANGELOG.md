# Changelog

## 0.1.0 — Unreleased
- Updated the GitHub README and added contribution guidelines.
- Documented bidirectional scrolling in split view as a post-MVP idea.
- Collected post-MVP plans and deferred ideas in [IDEAS.md](IDEAS.md).
- Initial product requirements, architecture and roadmap.
- Native local Markdown editor foundation.
- Added native SwiftUI navigation, tabs and TextKit 2 source/preview panes. Markdown AST rendering via swift-markdown.
- Added UTF-8 file store, atomic saves, local file/folder management, recent projects, native search and font settings.
- Added FSEvents monitoring and conflict protection: retain dirty buffer, reload explicitly, or save a copy.
- Added Xcode scheme, build/test scripts, offline fallback and XCTest coverage.
- Verified opening a project, nested Markdown, live preview, editing and saving to disk, tabs, external file creation/reload and conflict resolution in a running native app.
- Recorded initial debug bundle size in PERFORMANCE.md; full Xcode resolution and Instruments are pending in an unrestricted environment.
- Final offline build and XCTest run: 7 passed, 1 skipped because the restricted runner could not start FSEvents, 0 failures. FSEvents behavior was verified separately in the desktop app.
