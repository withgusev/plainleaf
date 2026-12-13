# Plainleaf

A native Markdown editor for macOS. Open a folder, edit your files, and read the formatted document alongside the source.

**macOS 14+** · **Early development (0.1.0)** · [MIT license](LICENSE)

[Build from source](#build-from-source) · [Roadmap](docs/ROADMAP.md) · [Changelog](docs/CHANGELOG.md) · [Contributing](CONTRIBUTING.md)

## Working with Plainleaf

- **Open a project.** Browse nested folders, switch between tabs, or open a single Markdown file from Finder. Your files stay in their original folders.
- **Write and review.** Switch between source, formatted preview, and split view. Preview tables, task lists, code blocks, and local images as you edit.
- **Keep control of changes.** Save explicitly with ⌘S. If another tool edits a file, Plainleaf reloads it when there are no unsaved changes. If you have local edits, you can keep them, reload from disk, or save a copy.
- **Work offline.** Editing requires no account. Plainleaf does not upload documents or automatically download remote images.

The interface is in English. Documents use UTF-8. The preview is read-only and shows raw HTML as text.

## Build from source

Requirements: macOS 14 or later, Xcode 26 or later (Swift 6.2+).

1. Open `Plainleaf.xcodeproj` in Xcode.
2. Select the **Plainleaf** scheme and **My Mac**, then Run (⌘R).
3. Choose **File → Open Project…** to navigate a folder, or **Open Markdown File…** to open an individual document.

From Terminal:

```sh
./scripts/build.sh
open build/Build/Products/Debug/Plainleaf.app
./scripts/test.sh
```

The first build may need network access to resolve swift-markdown and its dependencies.

If network access is restricted but SwiftPM already has the required **swift-markdown 0.7.3** and **swift-cmark 0.7.1** repositories in its cache, use the offline fallback:

```sh
./scripts/build-offline.sh --test
open build/Build/Products/Debug/Plainleaf.app
```

It compiles the same Swift sources and tests using SwiftPM and produces an ad-hoc signed macOS app bundle. It does not modify the existing SwiftPM cache. Set `SWIFTPM_REPOSITORY_CACHE` if using a different cache directory. The normal Xcode project is the preferred development workflow.

## Try it out

Open this repository with **File → Open Project…**, select `README.md`, and switch to split view. Open [the roadmap](docs/ROADMAP.md) in another tab to see how task lists render.

## Development

Plainleaf uses SwiftUI for layout, AppKit and TextKit 2 for editing and preview, and [swift-markdown](https://github.com/swiftlang/swift-markdown) for parsing.

See the [architecture](docs/ARCHITECTURE.md), [product requirements](docs/PRODUCT.md), and [verification notes](docs/VERIFICATION.md). The [ideas list](docs/IDEAS.md) is in Russian and includes proposals under discussion.
