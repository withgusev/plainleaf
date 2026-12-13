import SwiftUI
import AppKit

@main struct PlainleafApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var workspace = Workspace.shared
    @AppStorage("editorFontSize") private var fontSize = 15.0

    var body: some Scene {
        Window("Plainleaf", id: "main") {
            ContentView(workspace: workspace)
        }
        .defaultSize(width: 1100, height: 740)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Open Markdown File…") { workspace.chooseFile() }.keyboardShortcut("o")
                Button("Open Project…") { workspace.chooseProject() }.keyboardShortcut("o", modifiers: [.command, .shift])
                Menu("Recent Projects") {
                    ForEach(workspace.recentProjects, id: \.self) { url in
                        Button(url.lastPathComponent) { workspace.openProject(url) }
                    }
                }
                Divider()
                Button("New Markdown File…") {
                    if let root = workspace.root { workspace.create(in: root, folder: false) }
                }.keyboardShortcut("n").disabled(workspace.root == nil)
                Button("Close Tab") { if let doc = workspace.active { workspace.close(doc) } }
                    .keyboardShortcut("w").disabled(workspace.active == nil)
            }
            CommandGroup(replacing: .saveItem) {
                Button("Save") { workspace.saveActive() }.keyboardShortcut("s").disabled(workspace.active == nil)
                Button("Save Copy…") { if let doc = workspace.active { workspace.saveCopy(doc) } }
                    .keyboardShortcut("s", modifiers: [.command, .shift]).disabled(workspace.active == nil)
            }
            CommandMenu("Document") {
                Button("Find…") { if let doc = workspace.active { findInDocument(doc) } }
                    .keyboardShortcut("f").disabled(workspace.active == nil)
                Divider()
                Button("Reading Mode") { workspace.active?.mode = .reading }.keyboardShortcut("1")
                Button("Source Mode") { workspace.active?.mode = .source }.keyboardShortcut("2")
                Button("Split Mode") { workspace.active?.mode = .split }.keyboardShortcut("3")
                Divider()
                Button("Next Tab") { workspace.selectNext() }.keyboardShortcut("]", modifiers: [.command, .shift])
                Button("Previous Tab") { workspace.selectNext(true) }.keyboardShortcut("[", modifiers: [.command, .shift])
                Divider()
                Button("Increase Font Size") { fontSize = min(32, fontSize + 1) }.keyboardShortcut("+")
                Button("Decrease Font Size") { fontSize = max(10, fontSize - 1) }.keyboardShortcut("-")
                Button("Reset Font Size") { fontSize = 15 }.keyboardShortcut("0")
            }
        }
        Settings {
            Form {
                Slider(value: $fontSize, in: 10...32, step: 1) {
                    Text("Editor font size: \(Int(fontSize)) pt")
                }
                Button("Reset to Default") { fontSize = 15 }
            }
            .padding(24).frame(width: 360)
        }
    }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    func application(_ application: NSApplication, open urls: [URL]) {
        urls.forEach { Workspace.shared.open($0) }
    }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        for document in Workspace.shared.documents where document.dirty {
            if !Workspace.shared.canClose(document) { return .terminateCancel }
        }
        return .terminateNow
    }
}
