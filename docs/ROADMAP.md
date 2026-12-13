# Roadmap

See [post-MVP plans and deferred ideas](IDEAS.md).

Under consideration after MVP — [synchronized scrolling in split view](IDEAS.md#редактор-и-предпросмотр).

## 1 — Local Markdown editor (0.1)
- [x] 1.1 Xcode app, test target, documentation and MIT license.
- [x] 1.2 File tree, open local folders/files, recent projects and tabs.
- [x] 1.3 Source editor, native preview, split mode, save, search and shortcuts.
- [x] 1.4 File management, FSEvents monitoring and non-destructive conflict handling.
- [x] 1.5 Build an arm64 app, verify native opening/editing/saving, tabs, external reload and conflict UI; record bundle size.
- [ ] 1.6 Validate the normal Xcode build and all XCTest cases without the restricted build environment; run Release Instruments benchmarks.
- [ ] 1.7 Refine large-document/table layout, Finder launch, and regression testing of all keyboard shortcuts and file management.

## 2 — History & diff
- Design bounded local history, observed changes, checkpoints, restore and safe retention.
- Line/word diff, contextual hunk navigation and reversion.
- Conflict comparison and three-way resolution; Git history later.

## 3 — AI
- Provider abstraction and Codex CLI noninteractive structured responses.
- Selection-based contextual instruction; diff review, apply/reject/refine, stale selection check.
- Cancellation, errors, credentials and privacy tests.

## 4 — Release
- Instruments measurements, regression testing, signed/notarized distribution when credentials available.
- [x] Prepare the README and contribution guidelines.
- [ ] Prepare the installer, publish on GitHub with owner approval, and build the product website.
