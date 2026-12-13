import XCTest
@testable import TimeProjector

final class TimeProjectorTests: XCTestCase {
    func testPassedAndRemainingFractionsAreOpposites() {
        let start = Date(timeIntervalSinceReferenceDate: 1_000)
        let end = start.addingTimeInterval(100)
        var goal = Goal.preview
        goal.startsAt = start
        goal.deadline = end
        goal.direction = .passed
        XCTAssertEqual(goal.progress(at: start.addingTimeInterval(25)).displayFraction, 0.25, accuracy: 0.001)
        goal.direction = .remaining
        XCTAssertEqual(goal.progress(at: start.addingTimeInterval(25)).displayFraction, 0.75, accuracy: 0.001)
    }

    func testAutomaticGranularityAvoidsMinuteDotsForLongGoals() {
        XCTAssertEqual(TimeGranularity.automatic.component(for: 60 * 60), .minute)
        XCTAssertEqual(TimeGranularity.automatic.component(for: 60 * 60 * 24 * 6), .day)
    }
}
