import SwiftUI
import AppKit

struct ContentView: View {
    @ObservedObject var workspace: Workspace
    @AppStorage("editorFontSize") private var fontSize = 15.0
    @State private var visibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $visibility) {
            sidebar
                .navigationSplitViewColumnWidth(min: 190, ideal: 245, max: 420)
        } detail: {
            VStack(spacing: 0) {
                if !workspace.documents.isEmpty {
                    tabs
                    Divider()
                }
                if let doc = workspace.active {
                    DocumentView(document: doc, workspace: workspace, fontSize: fontSize)
                        .id(doc.id)
                } else {
                    welcome
                }
            }
            .frame(minWidth: 420, maxWidth: .infinity, maxHeight: .infinity)
        }
        .tint(.green)
        .frame(minWidth: 750, minHeight: 480)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button { workspace.chooseProject() } label: { Label("Open Project", systemImage: "folder") }
                    .help("Open Project (⇧⌘O)")
            }
            ToolbarItemGroup(placement: .primaryAction) {
                if let doc = workspace.active { DocumentToolbar(document: doc, workspace: workspace) }
            }
        }
        .alert("Plainleaf", isPresented: Binding(get: { workspace.errorMessage != nil }, set: { if !$0 { workspace.errorMessage = nil } })) {
            Button("OK", role: .cancel) { workspace.errorMessage = nil }
        } message: { Text(workspace.errorMessage ?? "") }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("WORKSPACE").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    Text(workspace.root?.lastPathComponent ?? "No project")
                        .font(.headline).lineLimit(1)
                }
                Spacer()
                if let root = workspace.root {
                    Button { workspace.create(in: root, folder: false) } label: { Image(systemName: "doc.badge.plus") }
                        .buttonStyle(.borderless).help("New Markdown file")
                    Button { workspace.create(in: root, folder: true) } label: { Image(systemName: "folder.badge.plus") }
                        .buttonStyle(.borderless).help("New folder")
                }
            }
            .padding(12)
            Divider()
            if workspace.root != nil {
                List {
                    ForEach(workspace.nodes) { node in TreeRow(node: node, workspace: workspace) }
                }
                .listStyle(.sidebar)
            } else {
                List {
                    Section("Recent projects") {
                        if workspace.recentProjects.isEmpty { Text("No recent projects").foregroundStyle(.secondary) }
                        ForEach(workspace.recentProjects, id: \.self) { url in
                            Button { workspace.openProject(url) } label: { Label(url.lastPathComponent, systemImage: "folder").lineLimit(1) }
                                .buttonStyle(.plain).help(url.path)
                        }
                    }
                }
                .listStyle(.sidebar)
            }
            Divider()
            Button { workspace.chooseProject() } label: { Label("Open Project…", systemImage: "folder.badge.plus") }
                .buttonStyle(.plain).padding(12)
        }
    }

    private var tabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 3) {
                ForEach(workspace.documents) { doc in
                    TabItem(document: doc, workspace: workspace, selected: workspace.activeID == doc.id)
                }
            }
            .padding(6)
        }
        .background(.quaternary.opacity(0.35))
    }

    private var welcome: some View {
        VStack(spacing: 16) {
            Image(systemName: "leaf.fill").font(.system(size: 48, weight: .light)).foregroundStyle(.green)
            Text("Plainleaf").font(.largeTitle.weight(.semibold))
            Text("A quiet place for your Markdown documents.")
                .font(.callout).foregroundStyle(.secondary)
            HStack {
                Button("Open Project…") { workspace.chooseProject() }.buttonStyle(.borderedProminent)
                Button("Open File…") { workspace.chooseFile() }
            }
            Text("Local files. Native editing. No account required.").font(.caption).foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct TreeRow: View {
    let node: FileNode
    @ObservedObject var workspace: Workspace
    @State private var expanded = false
    var body: some View {
        Group {
            if let children = node.children {
                DisclosureGroup(isExpanded: $expanded) {
                    ForEach(children) { child in TreeRow(node: child, workspace: workspace) }
                } label: {
                    Label(node.name, systemImage: "folder").lineLimit(1)
                        .contextMenu { actions }
                }
            } else {
                Button { workspace.open(node.url) } label: {
                    HStack {
                        Image(systemName: "doc.text").foregroundStyle(.secondary)
                        Text(node.name).lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 3)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(workspace.active?.url == node.url ? Color.green.opacity(0.13) : Color.clear)
                .contextMenu { actions }
                .help(node.url.path)
            }
        }
    }
    @ViewBuilder private var actions: some View {
        if node.isDirectory {
            Button("New Markdown File…") { workspace.create(in: node.url, folder: false) }
            Button("New Folder…") { workspace.create(in: node.url, folder: true) }
            Divider()
        }
        Button("Rename…") { workspace.rename(node) }
        Button("Reveal in Finder") { NSWorkspace.shared.activateFileViewerSelecting([node.url]) }
        Divider()
        Button("Move to Trash", role: .destructive) { workspace.trash(node) }
    }
}

private struct TabItem: View {
    @ObservedObject var document: OpenDocument
    @ObservedObject var workspace: Workspace
    let selected: Bool
    var body: some View {
        HStack(spacing: 8) {
            Button { workspace.activeID = document.id } label: {
                HStack(spacing: 6) {
                    Image(systemName: document.conflict ? "exclamationmark.triangle" : "doc.text")
                        .foregroundStyle(document.conflict ? Color.orange : Color.secondary)
                    Text(document.url.lastPathComponent).lineLimit(1)
                    if document.dirty { Circle().fill(Color.green).frame(width: 6, height: 6).accessibilityLabel("Unsaved") }
                }
                .padding(.vertical, 5)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button { workspace.close(document) } label: { Image(systemName: "xmark").font(.caption2.weight(.semibold)).padding(4) }
                .buttonStyle(.plain).foregroundStyle(.secondary).help("Close tab")
        }
        .padding(.horizontal, 9)
        .background(selected ? Color.green.opacity(0.12) : Color.clear, in: RoundedRectangle(cornerRadius: 6))
        .overlay(alignment: .bottom) { if selected { Capsule().fill(.green).frame(height: 2).padding(.horizontal, 7) } }
        .help(document.url.path)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

private struct DocumentToolbar: View {
    @ObservedObject var document: OpenDocument
    @ObservedObject var workspace: Workspace
    var body: some View {
        Picker("Mode", selection: $document.mode) {
            ForEach(EditorMode.allCases) { mode in Label(mode.rawValue, systemImage: mode.icon).tag(mode) }
        }
        .pickerStyle(.segmented).labelsHidden().help("Reading, source, or split view")
        Button { workspace.save(document) } label: { Label("Save", systemImage: "square.and.arrow.down") }
            .disabled(!document.dirty || document.conflict).help("Save (⌘S)")
        Button { findInDocument(document) } label: { Label("Find", systemImage: "magnifyingglass") }.help("Find (⌘F)")
    }
}

@MainActor func findInDocument(_ doc: OpenDocument) {
    guard let window = NSApp.keyWindow else { return }
    let target: NSTextView?
    if let focused = window.firstResponder as? NSTextView,
       focused.identifier?.rawValue == "Plainleaf.Source" || focused.identifier?.rawValue == "Plainleaf.Preview" {
        target = focused
    } else {
        target = findTextView(in: window.contentView, editable: doc.mode != .reading)
    }
    guard let target else { return }
    window.makeFirstResponder(target)
    let item = NSMenuItem()
    item.tag = NSTextFinder.Action.showFindInterface.rawValue
    target.performTextFinderAction(item)
}

@MainActor private func findTextView(in view: NSView?, editable: Bool) -> NSTextView? {
    guard let view else { return nil }
    if let text = view as? NSTextView, text.identifier?.rawValue == (editable ? "Plainleaf.Source" : "Plainleaf.Preview") { return text }
    for child in view.subviews {
        if let text = findTextView(in: child, editable: editable) { return text }
    }
    return nil
}

private struct DocumentView: View {
    @ObservedObject var document: OpenDocument
    @ObservedObject var workspace: Workspace
    let fontSize: Double
    @State private var rendered = NSAttributedString(string: "")
    @AppStorage(TypographySettings.key) private var typography = TypographySettings()
    private struct PreviewKey: Equatable { let text: String; let url: URL; let fontSize: Double; let mode: EditorMode; let typography: TypographySettings }
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "doc.text").foregroundStyle(.secondary)
                Text(document.url.lastPathComponent).font(.headline)
                Spacer()
                Text(document.dirty ? "Unsaved changes" : "Saved")
                    .font(.caption).foregroundStyle(document.dirty ? Color.orange : Color.secondary)
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            Divider()
            if document.conflict {
                HStack(alignment: .center) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                    Text("File changed or is missing on disk. Your edits are safe in this tab.")
                        .font(.callout)
                    Spacer()
                    Button("Reload…") { workspace.reload(document) }
                    Button("Save Copy…") { workspace.saveCopy(document) }
                }
                .padding(10).background(.orange.opacity(0.10))
            }
            Group {
                switch document.mode {
                case .reading: preview
                case .source: source
                case .split:
                    HSplitView {
                        source.frame(minWidth: 220)
                        preview.frame(minWidth: 220)
                    }
                }
            }
            Divider()
            HStack {
                Text(document.url.path).lineLimit(1).truncationMode(.middle)
                Spacer(minLength: 12)
                Text("\(Int(fontSize)) pt  ·  UTF-8")
            }
            .font(.caption).foregroundStyle(.secondary)
            .padding(.horizontal, 12).padding(.vertical, 6)
        }
        .task(id: PreviewKey(text: document.text, url: document.url, fontSize: fontSize, mode: document.mode, typography: typography)) {
            guard document.mode != .source else { return }
            if document.mode == .split {
                try? await Task.sleep(for: .milliseconds(160))
                guard !Task.isCancelled else { return }
            }
            rendered = MarkdownRenderer(fontSize: fontSize, baseURL: document.url.deletingLastPathComponent(), typography: typography).render(document.text)
        }
    }
    private var source: some View {
        VStack(spacing: 0) {
            paneHeader("MARKDOWN")
            SourceEditor(document: document, fontSize: fontSize)
        }
    }
    private var preview: some View {
        VStack(spacing: 0) {
            paneHeader("PREVIEW")
            PreviewEditor(rendered: rendered) { url in
                if url.isFileURL, FileStore.isMarkdown(url) { workspace.open(url) }
                else { NSWorkspace.shared.open(url) }
            }
        }
    }
    private func paneHeader(_ text: String) -> some View {
        HStack {
            Text(text).font(.caption2.weight(.medium)).foregroundStyle(.secondary)
            Spacer()
        }.padding(.horizontal, 14).padding(.vertical, 6).background(.quaternary.opacity(0.3))
    }
}
