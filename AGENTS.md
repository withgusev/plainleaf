# Plainleaf development guidelines

## Product
- Prioritize local files, speed, low resource use, accessibility and standard macOS behavior.
- Keep Markdown source authoritative; preserve user text and avoid lossy round trips.
- The owner decides substantial product changes; implement ordinary technical choices independently.

## Architecture
- SwiftUI for application layout, AppKit NSTextView with TextKit 2 for source and native preview.
- Use swift-markdown for parsing; no Electron, WebView, or rendering through HTML.
- Keep file I/O, parsing, watching and UI responsibilities separate. Prefer system APIs; justify every additional dependency.
- Never silently overwrite unsaved text or external changes. Use explicit saves and atomic writes.
- External integrations are optional; never send a whole project implicitly, never allow an AI provider to write the user's files directly.

## Workflow
- Deliver small working iterations. Update docs/CHANGELOG.md and the relevant product/architecture/roadmap docs.
- Run `./scripts/build.sh` and `./scripts/test.sh` before declaring an iteration complete.
- Measure performance rather than speculate; record device, macOS, build configuration and measurement method.
- Do not claim a manual or Instruments test has run unless it has.
