import XCTest
@testable import HumanTyperCore

final class KeyboardLayoutTests: XCTestCase {
    func testUSLayoutMapsCoreCharacters() {
        let a = KeyboardLayout.spec(for: "a", layout: .us)
        XCTAssertEqual(a?.keyCode, 0x00)
        XCTAssertEqual(a?.needsShift, false)
        XCTAssertEqual(a?.needsOption, false)

        let upperA = KeyboardLayout.spec(for: "A", layout: .us)
        XCTAssertEqual(upperA?.keyCode, 0x00)
        XCTAssertEqual(upperA?.needsShift, true)

        let openBrace = KeyboardLayout.spec(for: "{", layout: .us)
        XCTAssertEqual(openBrace?.keyCode, 0x21)
        XCTAssertEqual(openBrace?.needsShift, true)
    }

    func testTurkishQMapsNativeLettersAndOptionLayer() {
        XCTAssertEqual(KeyboardLayout.spec(for: "i", layout: .trQ)?.keyCode, 0x27)
        XCTAssertEqual(KeyboardLayout.spec(for: "ı", layout: .trQ)?.keyCode, 0x22)
        XCTAssertEqual(KeyboardLayout.spec(for: "ş", layout: .trQ)?.keyCode, 0x29)
        XCTAssertEqual(KeyboardLayout.spec(for: "ğ", layout: .trQ)?.keyCode, 0x21)
        XCTAssertEqual(KeyboardLayout.spec(for: "ü", layout: .trQ)?.keyCode, 0x1E)
        XCTAssertEqual(KeyboardLayout.spec(for: "ö", layout: .trQ)?.keyCode, 0x2B)
        XCTAssertEqual(KeyboardLayout.spec(for: "ç", layout: .trQ)?.keyCode, 0x2F)
        XCTAssertEqual(KeyboardLayout.spec(for: "\"", layout: .trQ)?.keyCode, 0x0A)
        XCTAssertEqual(KeyboardLayout.spec(for: "<", layout: .trQ)?.keyCode, 0x32)
        XCTAssertEqual(KeyboardLayout.spec(for: ">", layout: .trQ)?.needsShift, true)

        let lBrace = KeyboardLayout.spec(for: "{", layout: .trQ)
        XCTAssertEqual(lBrace?.keyCode, 0x1A)
        XCTAssertEqual(lBrace?.needsOption, true)

        let rBracket = KeyboardLayout.spec(for: "]", layout: .trQ)
        XCTAssertEqual(rBracket?.keyCode, 0x19)
        XCTAssertEqual(rBracket?.needsOption, true)
    }

    func testGermanQWERTZSwapsYAndZ() {
        XCTAssertEqual(KeyboardLayout.spec(for: "z", layout: .de)?.keyCode, 0x10)
        XCTAssertEqual(KeyboardLayout.spec(for: "y", layout: .de)?.keyCode, 0x06)
        XCTAssertEqual(KeyboardLayout.spec(for: "ß", layout: .de)?.keyCode, 0x1B)
        XCTAssertEqual(KeyboardLayout.spec(for: "@", layout: .de)?.needsOption, true)
    }

    func testInputSourceIDMapping() {
        XCTAssertEqual(InputSourceDetector.mapInputSourceID("com.apple.keylayout.Turkish-QWERTY-PC"), .trQ)
        XCTAssertEqual(InputSourceDetector.mapInputSourceID("com.apple.keylayout.US"), .us)
        XCTAssertEqual(InputSourceDetector.mapInputSourceID("com.apple.keylayout.British"), .uk)
        XCTAssertEqual(InputSourceDetector.mapInputSourceID("com.apple.keylayout.German"), .de)
    }
}
