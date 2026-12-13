# Verification — 0.1.0

2026-12-12, macOS 26.6.2 arm64, Xcode 27.2 / Swift 6.4.2.

## Build

- Xcode project and Info.plist pass plutil validation.
- Compiled the same app sources with SwiftPM against cached swift-markdown 0.7.3 and swift-cmark 0.7.1.
- Bundled and ad-hoc signed `build/Build/Products/Debug/Plainleaf.app`; codesign verification succeeded.
- Standard Xcode resolution could not complete inside the restricted agent runner (GitHub DNS and access to SwiftPM/Clang caches blocked). The offline build is a verified fallback, not evidence that the Xcode scheme was successfully built.

## Automated tests

7 passed, 1 skipped, 0 failures:

- Tree filtering, ordering, nested Markdown and symlink exclusion.
- Unicode and atomic save round trip.
- Rejection of external file modification/deletion.
- Invalid filename and invalid UTF-8 rejection.
- Reload of clean buffers and preservation of dirty buffers.
- Markdown AST formatting, links, tasks, and code.
- TextKit 2 for both editor and preview.
- FSEvents test skipped: the runner could not start the system stream. Verified manually below.

## Interactive smoke test

Performed in the actual app using disposable files under build/smoke:
1. Open project directory and select README.md.
2. Verify split view, headings, bold text and task list formatting.
3. Type Markdown, press Cmd+S and verify updated bytes on disk.
4. Expand nested directory, open Notes.md and see both tabs.
5. Create a new Markdown file and modify a clean open file externally; observe the new tree item and refreshed source/preview.
6. Edit open file without saving, change it on disk; verify warning, local draft preserved, Save disabled.
7. Reload through the explicit confirmation dialog and see external content.
8. Switch to read mode and open native find interface with Cmd+F.

## Remaining validation and limitations

- Full Xcode target build/test under an unrestricted user session, Finder document-opening, file-management actions and all shortcuts.
- Basic monospaced native table representation; layout of very wide tables and large documents needs polish and measurements.
- No three-way conflict merge or revision history yet. Save comparison is optimistic; cannot guarantee atomic compare-and-swap against uncoordinated external writers.
- Instruments measurements and performance results on large projects are not yet available.
