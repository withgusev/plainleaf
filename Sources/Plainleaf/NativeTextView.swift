import SwiftUI
import AppKit

enum NativeEditor {
    static func scrollView(editable: Bool, fontSize: CGFloat) -> NSScrollView {
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        let text = NSTextView(usingTextLayoutManager: true)
        text.identifier = NSUserInterfaceItemIdentifier(editable ? "Plainleaf.Source" : "Plainleaf.Preview")
        text.isEditable = editable; text.isSelectable = true
        text.isRichText = !editable; text.importsGraphics = false
        text.allowsUndo = editable
        text.usesFindBar = true; text.isIncrementalSearchingEnabled = true
        text.isAutomaticQuoteSubstitutionEnabled = false
        text.isAutomaticDashSubstitutionEnabled = false
        text.isAutomaticTextReplacementEnabled = false
        text.isAutomaticSpellingCorrectionEnabled = false
        text.isAutomaticLinkDetectionEnabled = false
        text.isContinuousSpellCheckingEnabled = false
        text.isAutomaticDataDetectionEnabled = false
        text.isVerticallyResizable = true; text.isHorizontallyResizable = false
        text.autoresizingMask = [.width]
        text.textContainer?.widthTracksTextView = true
        text.textContainer?.containerSize = NSSize(width: scroll.contentSize.width, height: CGFloat.greatestFiniteMagnitude)
        text.textContainerInset = NSSize(width: editable ? 20 : 30, height: 24)
        text.font = editable ? .monospacedSystemFont(ofSize: fontSize, weight: .regular) : .systemFont(ofSize: fontSize)
        text.backgroundColor = .textBackgroundColor
        text.textColor = .labelColor
        scroll.documentView = text
        return scroll
    }
}

struct SourceEditor: NSViewRepresentable {
    @ObservedObject var document: OpenDocument
    let fontSize: CGFloat

    func makeCoordinator() -> Coordinator { Coordinator(document) }
    func makeNSView(context: Context) -> NSScrollView {
        let scroll = document.sourceScrollView
        if let text = scroll.documentView as? NSTextView {
            text.delegate = context.coordinator
            if text.string != document.text {
                text.string = document.text; text.undoManager?.removeAllActions()
            }
        }
        return scroll
    }
    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let text = scroll.documentView as? NSTextView else { return }
        context.coordinator.document = document
        text.font = .monospacedSystemFont(ofSize: fontSize, weight: .regular)
        if text.string != document.text {
            let selection = text.selectedRange()
            text.string = document.text
            let length = (document.text as NSString).length
            text.setSelectedRange(NSRange(location: min(selection.location, length), length: 0))
            text.undoManager?.removeAllActions()
        }
    }
    final class Coordinator: NSObject, NSTextViewDelegate {
        var document: OpenDocument
        init(_ document: OpenDocument) { self.document = document }
        func textDidChange(_ notification: Notification) {
            if let text = notification.object as? NSTextView { document.text = text.string }
        }
    }
}

struct PreviewEditor: NSViewRepresentable {
    let rendered: NSAttributedString
    let onOpenURL: (URL) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(onOpenURL) }
    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NativeEditor.scrollView(editable: false, fontSize: 15)
        (scroll.documentView as? NSTextView)?.delegate = context.coordinator
        return scroll
    }
    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let text = scroll.documentView as? NSTextView else { return }
        context.coordinator.onOpenURL = onOpenURL
        if text.attributedString().isEqual(to: rendered) { return }
        text.textStorage?.setAttributedString(rendered)
    }
    final class Coordinator: NSObject, NSTextViewDelegate {
        var onOpenURL: (URL) -> Void
        init(_ onOpenURL: @escaping (URL) -> Void) { self.onOpenURL = onOpenURL }
        func textView(_ textView: NSTextView, clickedOnLink link: Any, at charIndex: Int) -> Bool {
            guard let url = link as? URL else { return false }
            onOpenURL(url); return true
        }
    }
}
