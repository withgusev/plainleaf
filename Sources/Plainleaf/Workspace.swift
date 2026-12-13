import AppKit
import SwiftUI
import UniformTypeIdentifiers

enum EditorMode: String, CaseIterable, Identifiable {
    case reading = "Read", source = "Edit", split = "Split"
    var id: String { rawValue }
    var icon: String {
        switch self { case .reading: "book"; case .source: "pencil"; case .split: "rectangle.split.2x1" }
    }
}

@MainActor final class OpenDocument: ObservableObject, Identifiable {
    let id = UUID()
    @Published var url: URL
    @Published var text: String
    @Published private(set) var baseline: String
    @Published var conflict = false
    @Published var mode: EditorMode = .split
    lazy var sourceScrollView = NativeEditor.scrollView(editable: true, fontSize: 14)
    private(set) var diskBytes: Data
    var dirty: Bool { text != baseline }
    init(url: URL, text: String, bytes: Data) {
        self.url = url; self.text = text; baseline = text; diskBytes = bytes
    }
    func saved(_ bytes: Data) { diskBytes = bytes; baseline = text; conflict = false }
    func reload(_ value: String, bytes: Data) { baseline = value; diskBytes = bytes; text = value; conflict = false }
    func observeDisk() {
        guard let (value, bytes) = try? FileStore.read(url) else { conflict = true; return }
        if bytes == diskBytes { conflict = false; return }
        if dirty { conflict = true } else { reload(value, bytes: bytes) }
    }
}

@MainActor final class Workspace: ObservableObject {
    static let shared = Workspace()
    @Published private(set) var root: URL?
    @Published private(set) var nodes: [FileNode] = []
    @Published private(set) var documents: [OpenDocument] = []
    @Published var activeID: UUID?
    @Published private(set) var recentProjects: [URL] = []
    @Published var errorMessage: String?
    private lazy var watcher = FileWatcher { [weak self] in self?.refresh() }
    var active: OpenDocument? { documents.first { $0.id == activeID } }
    init() {
        recentProjects = (UserDefaults.standard.stringArray(forKey: "recentProjects") ?? []).map { URL(fileURLWithPath: $0) }
    }
    func report(_ error: Error) { errorMessage = error.localizedDescription }
    func chooseProject() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false; panel.canChooseDirectories = true
        panel.message = "Choose a local project directory."
        if panel.runModal() == .OK, let url = panel.url { openProject(url) }
    }
    func openProject(_ url: URL) {
        let url = FileStore.canonical(url)
        do {
            let next = try FileStore.tree(url)
            root = url; nodes = next
            recentProjects.removeAll { $0 == url }
            recentProjects.insert(url, at: 0)
            recentProjects = Array(recentProjects.prefix(10))
            UserDefaults.standard.set(recentProjects.map(\.path), forKey: "recentProjects")
            updateWatch()
        } catch { report(error) }
    }
    func chooseFile() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true; panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = FileStore.extensions.compactMap { UTType(filenameExtension: $0) }
        if panel.runModal() == .OK { panel.urls.forEach(open) }
    }
    func open(_ input: URL) {
        let url = FileStore.canonical(input)
        guard FileStore.isMarkdown(url) else { report(FileStoreError.unsupportedFile); return }
        if let existing = documents.first(where: { $0.url == url }) { activeID = existing.id; return }
        do {
            let (text, bytes) = try FileStore.read(url)
            let doc = OpenDocument(url: url, text: text, bytes: bytes)
            documents.append(doc); activeID = doc.id; updateWatch()
        } catch { report(error) }
    }
    @discardableResult func save(_ doc: OpenDocument) -> Bool {
        guard doc.dirty else { return true }
        do {
            doc.saved(try FileStore.save(doc.text, to: doc.url, expected: doc.diskBytes))
            return true
        } catch {
            doc.observeDisk(); report(error); return false
        }
    }
    func saveActive() { if let active { save(active) } }
    func saveCopy(_ doc: OpenDocument) {
        let panel = NSSavePanel()
        panel.directoryURL = doc.url.deletingLastPathComponent()
        panel.nameFieldStringValue = doc.url.deletingPathExtension().lastPathComponent + " copy.md"
        panel.allowedContentTypes = [UTType(filenameExtension: "md") ?? .plainText]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard FileStore.canonical(url) != doc.url, !documents.contains(where: { $0.url == FileStore.canonical(url) }) else {
            errorMessage = "Choose a different file that is not already open."; return
        }
        do {
            try Data(doc.text.utf8).write(to: url, options: .atomic)
            refresh(); open(url)
        } catch { report(error) }
    }
    func reload(_ doc: OpenDocument) {
        if doc.dirty, !confirm("Discard local edits?", detail: "Reload the current version from disk. Unsaved edits will be lost.", action: "Reload") { return }
        do { let (text, bytes) = try FileStore.read(doc.url); doc.reload(text, bytes: bytes) }
        catch { report(error) }
    }
    func canClose(_ doc: OpenDocument) -> Bool {
        guard doc.dirty else { return true }
        let alert = NSAlert()
        alert.messageText = "Save changes to \(doc.url.lastPathComponent)?"
        alert.informativeText = "Your unsaved edits will be lost if you discard them."
        alert.addButton(withTitle: "Save"); alert.addButton(withTitle: "Cancel"); alert.addButton(withTitle: "Discard")
        switch alert.runModal() {
        case .alertFirstButtonReturn: return save(doc)
        case .alertThirdButtonReturn: return true
        default: return false
        }
    }
    func close(_ doc: OpenDocument) {
        guard let index = documents.firstIndex(where: { $0.id == doc.id }), canClose(doc) else { return }
        documents.remove(at: index)
        if activeID == doc.id { activeID = documents.isEmpty ? nil : documents[min(index, documents.count - 1)].id }
        updateWatch()
    }
    func selectNext(_ reverse: Bool = false) {
        guard !documents.isEmpty else { return }
        let index = documents.firstIndex { $0.id == activeID } ?? 0
        activeID = documents[(index + (reverse ? documents.count - 1 : 1)) % documents.count].id
    }
    func refresh() {
        if let root { nodes = (try? FileStore.tree(root)) ?? [] }
        documents.forEach { $0.observeDisk() }
    }
    private func updateWatch() {
        var directories = root.map { [$0] } ?? []
        directories += documents.filter { doc in !directories.contains { FileStore.contains($0, doc.url) } }.map { $0.url.deletingLastPathComponent() }
        watcher.watch(directories)
    }
    func create(in directory: URL, folder: Bool) {
        guard let name = prompt(folder ? "New Folder" : "New Markdown File", value: folder ? "Untitled Folder" : "Untitled.md") else { return }
        do {
            let url = try FileStore.child(named: name, in: directory, markdown: !folder)
            if folder { try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false) }
            else { try Data().write(to: url, options: .withoutOverwriting); open(url) }
            refresh()
        } catch { report(error) }
    }
    func rename(_ node: FileNode) {
        guard let name = prompt("Rename", value: node.name) else { return }
        do {
            let newURL = try FileStore.child(named: name, in: node.url.deletingLastPathComponent(), markdown: !node.isDirectory)
            if newURL == node.url { return }
            try FileManager.default.moveItem(at: node.url, to: newURL)
            for doc in documents where FileStore.contains(node.url, doc.url) {
                let suffix = doc.url.pathComponents.dropFirst(node.url.pathComponents.count)
                doc.url = suffix.reduce(newURL) { $0.appendingPathComponent($1) }
            }
            refresh(); updateWatch()
        } catch { report(error) }
    }
    func trash(_ node: FileNode) {
        let affected = documents.filter { FileStore.contains(node.url, $0.url) }
        guard !affected.contains(where: { $0.dirty }) else { errorMessage = "Save or discard edits in affected tabs before moving this item to Trash."; return }
        guard confirm("Move \(node.name) to Trash?", detail: "You can recover it in Finder.", action: "Move to Trash") else { return }
        do {
            try FileManager.default.trashItem(at: node.url, resultingItemURL: nil)
            affected.forEach(close); refresh()
        } catch { report(error) }
    }
    private func prompt(_ title: String, value: String) -> String? {
        let alert = NSAlert(); alert.messageText = title
        alert.addButton(withTitle: "OK"); alert.addButton(withTitle: "Cancel")
        let field = NSTextField(string: value); field.frame = NSRect(x: 0, y: 0, width: 300, height: 24)
        alert.accessoryView = field; alert.window.initialFirstResponder = field
        return alert.runModal() == .alertFirstButtonReturn ? field.stringValue : nil
    }
    private func confirm(_ title: String, detail: String, action: String) -> Bool {
        let alert = NSAlert(); alert.messageText = title; alert.informativeText = detail
        alert.addButton(withTitle: "Cancel"); alert.addButton(withTitle: action)
        return alert.runModal() == .alertSecondButtonReturn
    }
}
