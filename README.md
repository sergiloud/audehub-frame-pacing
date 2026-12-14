# AudeHub Frame Pacing

A small, dependency-free Swift library extracted from AudeHub's frame-pacing scorer. It measures the quality of UI motion from timestamps reported by the renderer. It does not capture frames, call a DAW, or access system or user records.

```swift
import AudeHubFramePacing

let result = FramePacingMetrics(
    framePresentationSeconds: timestamps,
    targetFPS: 60,
    phaseDurationSeconds: 2.0
)
print(result.report)
```

Pass elapsed **seconds** for timestamps, in presentation order. The optional measured phase includes stalls before the first and after the last presented frame. Reports include cadence and whole-phase FPS, median and p95 frame intervals, hitch counts, and reasons a run did not meet the pacing budget. Refresh rates above 1,000 FPS, nonpositive values and nonfinite values are marked invalid. The pacing budget is a regression check, not a promise about a device's performance.

With Swift 5.9 or later, run `swift test` to exercise steady 60 Hz, a long stall, a longer capture phase, and invalid refresh input. Inputs are synthetic. GitHub Actions runs the same tests on Linux.

This is the frame-pacing library, not the AudeHub application. It is independently distributed under the [MIT License](LICENSE).
