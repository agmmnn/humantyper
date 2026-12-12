import XCTest
@testable import HumanTyperCore

final class CadenceMetricsTests: XCTestCase {
    func testHumanScheduleScoresHigherThanRoboticConstantSchedule() {
        let text = """
        async function processEvents(items: string[]): Promise<number> {
          const valid = items.filter(item => item.length > 0);
          return valid.length;
        }
        """
        let cfg = TypingConfig(layout: .us, profile: BuiltinProfiles.developer, seed: 77)
        let schedule = TypingScheduler(config: cfg).generate(for: text)

        XCTAssertGreaterThanOrEqual(schedule.stats.cadence.overallScore, 0.70, "Human-modeled schedule should score Natural/high")

        // Compare against completely constant robotic timings
        let roboticDwells = Array(repeating: 80.0, count: 100)
        let roboticIKIs = Array(repeating: 120.0, count: 100)
        let roboticReport = CadenceAnalyzer.analyze(
            dwells: roboticDwells,
            ikis: roboticIKIs,
            rolloverCount: 0,
            typoCount: 0,
            keystrokeCount: 100
        )
        XCTAssertLessThan(roboticReport.overallScore, 0.45, "Constant robotic timings must score low")
        XCTAssertEqual(roboticReport.rating, "Mechanical")
    }
}
