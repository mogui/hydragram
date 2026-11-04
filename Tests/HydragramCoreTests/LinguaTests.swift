import Foundation
import XCTest

final class LinguaTests: XCTestCase {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    func testEveryTextOfTheAppHasItsEnglishTranslation() throws {
        let table = try XCTUnwrap(NSDictionary(contentsOf: root.appendingPathComponent("Resources/en.lproj/Localizable.strings")) as? [String: String])
        let pattern = try NSRegularExpression(pattern: #"loc\("((?:[^"\\]|\\.)*)""#)
        let sources = try FileManager.default.subpathsOfDirectory(atPath: root.appendingPathComponent("Sources").path).filter { $0.hasSuffix(".swift") }
        var missing: [String] = []
        for path in sources {
            let text = try String(contentsOf: root.appendingPathComponent("Sources").appendingPathComponent(path), encoding: .utf8)
            for match in pattern.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                let key = String(text[Range(match.range(at: 1), in: text)!]).replacingOccurrences(of: #"\""#, with: "\"")
                if table[key] == nil { missing.append(key) }
            }
        }
        XCTAssertEqual(missing, [])
    }
}
