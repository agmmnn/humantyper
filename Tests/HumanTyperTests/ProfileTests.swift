import XCTest
@testable import HumanTyperCore

final class ProfileTests: XCTestCase {
    func testWebCalibrationExtractsDwellIKIRolloverAndBigrams() {
        // Synthesize realistic browser keydown/keyup events for "the the the "
        var samples: [CalibrationKeyEvent] = []
        let seq = Array("the the the the ")
        var t = 1000.0
        for (idx, ch) in seq.enumerated() {
            let code = ch == " " ? "Space" : "Key\(String(ch).uppercased())"
            let down = t
            // Alternate slight rollover on "h" -> "e"
            let dwell = (idx % 2 == 0) ? 90.0 : 78.0
            let up = down + dwell
            samples.append(CalibrationKeyEvent(type: "down", key: String(ch), code: code, tsMs: down))
            samples.append(CalibrationKeyEvent(type: "up", key: String(ch), code: code, tsMs: up))
            t += (ch == "h") ? 65.0 : 155.0
        }

        let profile = ProfileCalibrator.extract(fromWebSamples: samples, name: "Unit Test Profile!")
        XCTAssertEqual(profile.name, "unit-test-profile")
        XCTAssertEqual(profile.keystrokeCount, seq.count)
        XCTAssertGreaterThan(profile.medianDwellMs, 60.0)
        XCTAssertLessThan(profile.medianDwellMs, 110.0)
        XCTAssertGreaterThan(profile.rolloverRate, 0.0)
        XCTAssertNotNil(profile.bigramMedianIKIMs["th"])
        XCTAssertNotNil(profile.bigramMedianIKIMs["he"])
    }

    func testBuiltinProfilesAreAllPresent() {
        XCTAssertEqual(BuiltinProfiles.all.count, 5)
        XCTAssertNotNil(BuiltinProfiles.named("developer"))
        XCTAssertNotNil(BuiltinProfiles.named("relaxed-dev"))
        XCTAssertEqual(BuiltinProfiles.named("relaxed-dev")?.bigramMedianIKIMs.count, 80)
        XCTAssertNotNil(BuiltinProfiles.named("casual"))
        XCTAssertNotNil(BuiltinProfiles.named("fast-touch"))
        XCTAssertNotNil(BuiltinProfiles.named("hunt-and-peck"))
    }
}
