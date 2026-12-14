import AppKit
import XCTest
@testable import Plainleaf

final class TypographyTests: XCTestCase {
    func testHeadingPreferences() {
        var settings = TypographySettings()
        XCTAssertEqual(settings.headings, Array(repeating: BlockSpacing(before: 0, after: 12), count: 6))
        settings.headings[5] = BlockSpacing(before: 100, after: 0)
        XCTAssertEqual(TypographySettings(rawValue: settings.rawValue), settings)
        settings.headings[0].before = -1
        XCTAssertNil(TypographySettings(rawValue: settings.rawValue))
        XCTAssertNil(TypographySettings(rawValue: "{}"))
    }

    func testPreviewSpacing() throws {
        var settings = TypographySettings()
        settings.headings = [
            .init(before: 40, after: 12), .init(before: 24, after: 18),
            .init(before: 8, after: 5), .init(before: 10, after: 0),
            .init(before: 0, after: 0), .init(before: 100, after: 100)
        ]
        let renderer = MarkdownRenderer(fontSize: 15, baseURL: URL(fileURLWithPath: "/"), typography: settings)
        let result = renderer.render("# A\n## B\n### C\nD\n#### E\n##### F\n###### G")
        XCTAssertEqual(result.string, "A\nB\nC\nD\nE\nF\nG\n")
        let styles = try stride(from: 0, to: result.length, by: 2).map {
            try XCTUnwrap(result.attribute(.paragraphStyle, at: $0, effectiveRange: nil) as? NSParagraphStyle)
        }
        XCTAssertEqual(styles.map(\.paragraphSpacingBefore), [0, 12, 0, 0, 10, 0, 100])
        XCTAssertEqual(styles.map(\.paragraphSpacing), [12, 18, 5, 7, 0, 0, 100])
    }
}
