import XCTest
import AudeHubFramePacing

final class FramePacingMetricsTests: XCTestCase {
    func testSteady60Hz() {
        let m = FramePacingMetrics(framePresentationSeconds: (0..<120).map { Double($0) / 60 }, targetFPS: 60)
        XCTAssertTrue(m.passed)
        XCTAssertEqual(m.observedFPS, 60, accuracy: 0.001)
        XCTAssertEqual(m.hitchCount, 0)
    }

    func testGap() {
        let times = (0..<120).map { Double($0) / 60 + ($0 >= 60 ? 0.1 : 0) }
        let m = FramePacingMetrics(framePresentationSeconds: times, targetFPS: 60)
        XCTAssertFalse(m.passed)
        XCTAssertEqual(m.severeHitchCount, 1)
    }

    func testWholePhaseIncludesStallsOutsideFrameCadence() {
        let times = (0..<120).map { Double($0) / 60 }
        let m = FramePacingMetrics(framePresentationSeconds: times, targetFPS: 60, phaseDurationSeconds: 3)
        XCTAssertEqual(m.cadenceFPS, 60, accuracy: 0.001)
        XCTAssertEqual(m.observedFPS, 40, accuracy: 0.001)
        XCTAssertFalse(m.passed)
    }
    func testUnrealisticRefreshRateFailsWithoutOverflow() {
        let m = FramePacingMetrics(framePresentationSeconds: [0, 0.016], targetFPS: 1e30)
        XCTAssertFalse(m.passed)
        XCTAssertTrue(m.failures.contains("invalid-target-refresh-rate"))
    }
}
