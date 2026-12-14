import Foundation

/// Scores consecutive frames that the window server reports as presented.
/// A review phase passes only when it has enough samples and stays within
/// refresh-relative pacing limits; this is a test budget, not a guarantee.
public struct FramePacingMetrics: Sendable, Equatable {
    public let targetFPS: Double
    public let frameCount: Int
    public let durationSeconds: Double
    public let observedFPS: Double
    public let cadenceFPS: Double
    public let phaseDurationSeconds: Double?
    public let medianIntervalMilliseconds: Double
    public let p95IntervalMilliseconds: Double
    public let maximumIntervalMilliseconds: Double
    public let hitchCount: Int
    public let severeHitchCount: Int
    public let invalidTimestampCount: Int
    public let failures: [String]

    public var passed: Bool { failures.isEmpty }

    public init(framePresentationSeconds: [Double], targetFPS: Double, phaseDurationSeconds: Double? = nil) {
        self.targetFPS = targetFPS.isFinite && targetFPS > 0 && targetFPS <= 1_000 ? targetFPS : 0
        frameCount = framePresentationSeconds.count

        var invalid = 0
        let finiteTimes = framePresentationSeconds.filter { value in
            if value.isFinite { return true }
            invalid += 1
            return false
        }
        var intervals: [Double] = []
        for (previous, current) in zip(finiteTimes, finiteTimes.dropFirst()) {
            let interval = current - previous
            if interval.isFinite && interval > 0 { intervals.append(interval) }
            else { invalid += 1 }
        }
        invalidTimestampCount = invalid

        let duration = intervals.reduce(0,+)
        durationSeconds = duration
        cadenceFPS = duration > 0 ? Double(intervals.count) / duration : 0
        let invalidPhaseDuration = phaseDurationSeconds.map { !$0.isFinite || $0 <= 0 } ?? false
        self.phaseDurationSeconds = phaseDurationSeconds.map { $0.isFinite && $0 > 0 ? $0 : 0 }
        // Inter-frame cadence alone excludes stalls before the first frame and
        // after the last one. Score the complete measured phase when supplied.
        if let phase = self.phaseDurationSeconds {
            observedFPS = phase > 0 ? min(cadenceFPS,Double(frameCount) / phase) : 0
        } else { observedFPS = cadenceFPS }
        let sorted = intervals.sorted()
        func percentile(_ fraction: Double) -> Double {
            guard !sorted.isEmpty else { return 0 }
            let index = max(0,min(sorted.count - 1,Int(ceil(Double(sorted.count) * fraction)) - 1))
            return sorted[index] * 1_000
        }
        medianIntervalMilliseconds = percentile(0.50)
        p95IntervalMilliseconds = percentile(0.95)
        maximumIntervalMilliseconds = (sorted.last ?? 0) * 1_000

        let period = self.targetFPS > 0 ? 1 / self.targetFPS : .infinity
        hitchCount = intervals.filter { $0 > period * 1.5 }.count
        severeHitchCount = intervals.filter { $0 > period * 3 }.count

        var reasons: [String] = []
        if invalidPhaseDuration { reasons.append("invalid-phase-duration") }
        if self.targetFPS == 0 { reasons.append("invalid-target-refresh-rate") }
        let minimumFrames = self.targetFPS > 0 ? max(24,Int(ceil(self.targetFPS))) : 24
        if frameCount < minimumFrames { reasons.append("insufficient-presented-frames") }
        if self.targetFPS > 0 && observedFPS < self.targetFPS * 0.90 { reasons.append("average-fps-below-90-percent-of-target") }
        if self.targetFPS > 0 && p95IntervalMilliseconds > period * 1_000 * 1.5 { reasons.append("p95-frame-interval-exceeds-1.5-refresh-periods") }
        if hitchCount > 0 { reasons.append("frame-gap-exceeds-1.5-refresh-periods") }
        if invalid > 0 { reasons.append("non-monotonic-or-invalid-display-timestamp") }
        failures = reasons
    }

    public var report: [String: Any] {
        var result: [String:Any] = [
            "targetFPS":targetFPS,
            "frameCount":frameCount,
            "durationSeconds":durationSeconds,
            "observedFPS":observedFPS,
            "cadenceFPS":cadenceFPS,
            "medianIntervalMilliseconds":medianIntervalMilliseconds,
            "p95IntervalMilliseconds":p95IntervalMilliseconds,
            "maximumIntervalMilliseconds":maximumIntervalMilliseconds,
            "hitchCount":hitchCount,
            "severeHitchCount":severeHitchCount,
            "invalidTimestampCount":invalidTimestampCount,
            "passed":passed,
            "failures":failures
        ]
        if let phaseDurationSeconds { result["phaseDurationSeconds"] = phaseDurationSeconds }
        return result
    }
}
