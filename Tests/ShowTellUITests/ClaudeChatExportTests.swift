import AppKit
import ShowTellCore
import XCTest
@testable import ShowTellUI

@MainActor
final class ClaudeChatExportTests: XCTestCase {
    /// What "Copy quick shots to the clipboard" relies on: the text and the screenshot both land on the pasteboard.
    func testWritePutsTextAndImageOnPasteboard() {
        let pasteboard = NSPasteboard.withUniqueName() // never the person's own clipboard
        defer { pasteboard.releaseGlobally() }
        let image = Data([0xFF, 0xD8, 0xFF])

        XCTAssertTrue(ClaudeChatExport.write(.init(text: "hello", images: [image]), sessionId: "s", to: pasteboard))

        XCTAssertEqual(pasteboard.string(forType: .string), "hello")
        XCTAssertEqual(pasteboard.pasteboardItems?.count, 2)
        XCTAssertEqual(pasteboard.pasteboardItems?.last?.data(forType: .init("public.jpeg")), image)
    }

    func testCopiedNoteSaysWhatIsMissing() {
        XCTAssertEqual(ClaudeChatExport.copiedNote(hasImage: true, hasWords: true), "Copied to clipboard")
        XCTAssertEqual(ClaudeChatExport.copiedNote(hasImage: false, hasWords: true), "Copied to clipboard without the screenshot")
        XCTAssertEqual(ClaudeChatExport.copiedNote(hasImage: true, hasWords: false), "Copied to clipboard without your words (speech model not ready)")
        XCTAssertEqual(ClaudeChatExport.copiedNote(hasImage: false, hasWords: false), "Copied to clipboard without the screenshot or your words")
    }
}
