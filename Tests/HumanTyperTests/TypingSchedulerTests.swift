import XCTest
@testable import HumanTyperCore

final class TypingSchedulerTests: XCTestCase {
    func testBalancedKeyDownAndKeyUpEventsAndReleasedModifiers() {
        let sample = "Hello, world! const x = { a: [1, 2], b: \"ok\" };\nreturn x;"
        let config = TypingConfig(
            layout: .trQ,
            profile: BuiltinProfiles.developer,
            seed: 12345
        )
        let schedule = TypingScheduler(config: config).generate(for: sample)

        let downs = schedule.events.filter { $0.kind == .keyDown }
        let ups = schedule.events.filter { $0.kind == .keyUp }
        XCTAssertEqual(downs.count, ups.count, "Every keyDown must have a matching keyUp")
        XCTAssertGreaterThan(schedule.stats.totalKeystrokes, sample.count - 5)

        // Timestamps must be monotonically non-decreasing
        for i in 1..<schedule.events.count {
            XCTAssertGreaterThanOrEqual(schedule.events[i].timestampMs, schedule.events[i - 1].timestampMs)
        }

        // Modifiers must be cleanly released by the end
        if let lastFlag = schedule.events.last(where: { $0.kind == .flagsChanged }) {
            XCTAssertTrue(lastFlag.flags.isEmpty, "All modifiers must be released at end of schedule")
        }
    }

    func testDeterministicSeedingProducesIdenticalSchedule() {
        let text = "Deterministic seeding verifies reproducibility across runs."
        let cfg = TypingConfig(layout: .us, profile: BuiltinProfiles.developer, seed: 999)
        let s1 = TypingScheduler(config: cfg).generate(for: text)
        let s2 = TypingScheduler(config: cfg).generate(for: text)

        XCTAssertEqual(s1.events.count, s2.events.count)
        XCTAssertEqual(s1.stats.durationMs, s2.stats.durationMs, accuracy: 1e-6)
        XCTAssertEqual(s1.stats.rolloverCount, s2.stats.rolloverCount)
        XCTAssertEqual(s1.stats.typoCount, s2.stats.typoCount)
    }

    func testRolloverOccursOnFastProfile() {
        let text = "The quick brown fox jumps over the lazy dog while alternating hands smoothly across the home row."
        let cfg = TypingConfig(
            rolloverRate: 0.50,
            typoRate: 0.0,
            layout: .us,
            thinkFactor: 0.0,
            profile: BuiltinProfiles.fastTouch,
            seed: 42
        )
        let schedule = TypingScheduler(config: cfg).generate(for: text)
        XCTAssertGreaterThan(schedule.stats.rolloverCount, 0, "Rollover should occur for alternating hands")
    }

    func testPrintableKeysCarryUnicodeStrings() {
        let cfg = TypingConfig(typoRate: 0.0, layout: .trQ, profile: BuiltinProfiles.casual, seed: 7)
        let schedule = TypingScheduler(config: cfg).generate(for: "abc{}")
        let downs = schedule.events.filter { $0.kind == .keyDown }
        XCTAssertEqual(downs.compactMap(\.unicodeString), ["a", "b", "c", "{", "}"])
    }
}
