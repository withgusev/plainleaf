import XCTest
import AppKit
@testable import Plainleaf

final class PlainleafTests: XCTestCase {
    private func temporaryDirectory() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: dir) }
        return dir
    }

    func testTreeFiltersAndSorts() throws {
        let root = try temporaryDirectory()
        let folder = root.appendingPathComponent("Docs", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        try Data("# Hello".utf8).write(to: folder.appendingPathComponent("README.MD"))
        try Data().write(to: root.appendingPathComponent("a.md"))
        try Data().write(to: root.appendingPathComponent(".secret.md"))
        try Data().write(to: root.appendingPathComponent("ignored.txt"))
        try FileManager.default.createSymbolicLink(at: root.appendingPathComponent("loop"), withDestinationURL: root)
        let tree = try FileStore.tree(root)
        XCTAssertEqual(tree.map(\.name), ["Docs", "a.md"])
        XCTAssertEqual(tree.first?.children?.map(\.name), ["README.MD"])
    }

    func testRoundTripAndAtomicSave() throws {
        let root = try temporaryDirectory()
        let url = root.appendingPathComponent("file.md")
        let original = "# Привет 🌿\r\n\r\n- [x] Done\n"
        let bytes = Data(original.utf8)
        try bytes.write(to: url)
        let (text, expected) = try FileStore.read(url)
        XCTAssertEqual(text, original)
        let new = text + "\n**Edited**"
        let saved = try FileStore.save(new, to: url, expected: expected)
        XCTAssertEqual(try Data(contentsOf: url), saved)
        XCTAssertEqual(try FileStore.read(url).0, new)
    }

    func testSaveRejectsConcurrentChangesAndDeletion() throws {
        let root = try temporaryDirectory()
        let url = root.appendingPathComponent("conflict.md")
        let old = Data("old".utf8)
        let external = Data("external".utf8)
        try old.write(to: url)
        try external.write(to: url)
        XCTAssertThrowsError(try FileStore.save("local", to: url, expected: old))
        XCTAssertEqual(try Data(contentsOf: url), external)
        try FileManager.default.removeItem(at: url)
        XCTAssertThrowsError(try FileStore.save("local", to: url, expected: external))
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
    }

    func testInvalidNamesAndUTF8() throws {
        let root = try temporaryDirectory()
        XCTAssertThrowsError(try FileStore.child(named: "../oops", in: root, markdown: true))
        XCTAssertThrowsError(try FileStore.child(named: "", in: root, markdown: true))
        XCTAssertEqual(try FileStore.child(named: "Plan", in: root, markdown: true).lastPathComponent, "Plan.md")
        let url = root.appendingPathComponent("invalid.md")
        try Data([0xff, 0xfe]).write(to: url)
        XCTAssertThrowsError(try FileStore.read(url))
    }

    @MainActor func testDocumentReloadAndConflict() throws {
        let root = try temporaryDirectory()
        let url = root.appendingPathComponent("file.md")
        let initial = Data("first".utf8); try initial.write(to: url)
        let document = OpenDocument(url: url, text: "first", bytes: initial)
        try Data("external".utf8).write(to: url)
        document.observeDisk()
        XCTAssertEqual(document.text, "external"); XCTAssertFalse(document.dirty)
        document.text = "local"
        try Data("other".utf8).write(to: url)
        document.observeDisk()
        XCTAssertTrue(document.conflict); XCTAssertTrue(document.dirty)
        XCTAssertEqual(document.text, "local")
    }

    @MainActor func testNativeRenderer() throws {
        let root = try temporaryDirectory()
        let source = """
        # Title

        **Bold** and *Italic*, ~~strike~~, `inline`.

        - [x] Checked
        - [ ] Pending

        > Quote

        | A | B |
        |---|---|
        | C | D |

        [site](https://example.com)

        ```swift
        let n = 1
        ```

        ---
        """
        let rendered = MarkdownRenderer(fontSize: 15, baseURL: root).render(source)
        for token in ["Title", "Bold", "Italic", "strike", "inline", "☑", "☐", "Quote", "C", "D", "site", "let n = 1", "━"] {
            XCTAssertTrue(rendered.string.contains(token), token)
        }
        XCTAssertFalse(rendered.string.contains("**Bold**"))
        let ns = rendered.string as NSString
        let titleFont = rendered.attribute(.font, at: ns.range(of: "Title").location, effectiveRange: nil) as? NSFont
        XCTAssertGreaterThan(titleFont?.pointSize ?? 0, 15)
        XCTAssertEqual(rendered.attribute(.link, at: ns.range(of: "site").location, effectiveRange: nil) as? URL, URL(string: "https://example.com"))
    }

    @MainActor func testTextKit2() {
        let scroll = NativeEditor.scrollView(editable: true, fontSize: 15)
        let view = scroll.documentView as? NSTextView
        XCTAssertNotNil(view?.textLayoutManager)
        XCTAssertTrue(view?.allowsUndo == true)
        XCTAssertTrue(view?.usesFindBar == true)
        let preview = NativeEditor.scrollView(editable: false, fontSize: 15).documentView as? NSTextView
        preview?.textStorage?.setAttributedString(NSAttributedString(string: "Native preview"))
        XCTAssertNotNil(preview?.textLayoutManager)
        XCTAssertFalse(preview?.isEditable ?? true)
    }

    func testWatcherDetectsExternalWrite() throws {
        let root = try temporaryDirectory()
        let change = expectation(description: "FSEvents callback")
        change.assertForOverFulfill = false
        let watcher = FileWatcher { change.fulfill() }
        watcher.watch([root])
        defer { watcher.stop() }
        try XCTSkipUnless(watcher.isRunning, "FSEvents service is unavailable in this execution environment.")
        // Allow the registration to reach fseventsd before generating the event.
        let registered = expectation(description: "Registration settled")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { registered.fulfill() }
        wait(for: [registered], timeout: 2)
        try Data("AI edit".utf8).write(to: root.appendingPathComponent("new.md"))
        wait(for: [change], timeout: 5)
    }
}
