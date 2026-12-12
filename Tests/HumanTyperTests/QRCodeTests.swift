import XCTest
@testable import HumanTyperCore

final class QRCodeTests: XCTestCase {
    func testGeneratesValidMatrixAndTerminalString() {
        let url = "http://192.168.1.42:8765"
        guard let matrix = QRCode.matrix(for: url) else {
            XCTFail("Expected non-nil QR matrix")
            return
        }
        // Minimum QR Version 1 is 21x21 + 2 quiet zone = 23x23
        XCTAssertGreaterThanOrEqual(matrix.count, 23)
        XCTAssertEqual(matrix.count, matrix[0].count)

        let rendered = QRCode.renderTerminal(for: url)
        XCTAssertNotNil(rendered)
        XCTAssertTrue(rendered!.contains("█"))
    }
}
