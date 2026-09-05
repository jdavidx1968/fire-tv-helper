import Foundation

/// A single motion sample, already resolved into vehicle-relative axes.
/// - longitudinal: forward (+) / backward (-) acceleration, in g
/// - lateral: right (+) / left (-) acceleration, in g
struct MotionSample {
    let timestamp: TimeInterval
    let longitudinal: Double
    let lateral: Double
}

/// Turns a stream of motion samples into driving events, using the configured thresholds.
/// Pure and CoreMotion-free so the detection rules can be reasoned about (and unit tested)
/// independently of the sensor plumbing in `MotionMonitor`.
final class DrivingAnalyzer {
    private let settings: ThresholdSettings

    private var previousSample: MotionSample?
    private var lastEventTimestamp: TimeInterval = -.infinity
    private var lastCategoryTimestamp: [DrivingEventType: TimeInterval] = [:]

    // Tracks a sustained "trying to accelerate, but sluggishly" window.
    private var sluggishAccelStartTime: TimeInterval?
    private var sluggishAccelFired = false

    init(settings: ThresholdSettings) {
        self.settings = settings
    }

    func reset() {
        previousSample = nil
        lastEventTimestamp = -.infinity
        lastCategoryTimestamp.removeAll()
        sluggishAccelStartTime = nil
        sluggishAccelFired = false
    }

    /// Feed one new sample; returns the highest-priority event to announce, if any fired
    /// and cooldowns allow it.
    func process(_ sample: MotionSample) -> DrivingEventType? {
        defer { previousSample = sample }

        var candidates: [(DrivingEventType, Double)] = []

        // --- Acceleration ---
        if sample.longitudinal > settings.accelerationTooFastThreshold {
            candidates.append((.accelerationTooFast, sample.longitudinal))
            sluggishAccelStartTime = nil
            sluggishAccelFired = false
        } else if sample.longitudinal > settings.accelerationIntentThreshold {
            // Driver is trying to speed up, but not hard enough to be "too fast".
            if sluggishAccelStartTime == nil {
                sluggishAccelStartTime = sample.timestamp
                sluggishAccelFired = false
            }
            if sample.longitudinal < settings.accelerationTooSlowThreshold,
               let start = sluggishAccelStartTime,
               !sluggishAccelFired,
               sample.timestamp - start >= settings.accelerationSustainedDuration {
                candidates.append((.accelerationTooSlow, sample.longitudinal))
                sluggishAccelFired = true
            } else if sample.longitudinal >= settings.accelerationTooSlowThreshold {
                // Sped up enough mid-window; stop tracking sluggishness.
                sluggishAccelStartTime = nil
                sluggishAccelFired = false
            }
        } else {
            sluggishAccelStartTime = nil
            sluggishAccelFired = false
        }

        // --- Deceleration / braking ---
        if sample.longitudinal < -settings.decelerationTooFastThreshold {
            candidates.append((.decelerationTooFast, sample.longitudinal))
        }
        if let previous = previousSample, sample.longitudinal < 0 {
            let dt = sample.timestamp - previous.timestamp
            if dt > 0 {
                let jerk = (sample.longitudinal - previous.longitudinal) / dt
                if jerk < -settings.decelerationAbruptJerkThreshold {
                    candidates.append((.decelerationAbrupt, jerk))
                }
            }
        }

        // --- Cornering ---
        let lateralMagnitude = abs(sample.lateral)
        if lateralMagnitude > settings.corneringTooFastThreshold {
            candidates.append((.corneringTooFast, lateralMagnitude))
        }
        if let previous = previousSample {
            let dt = sample.timestamp - previous.timestamp
            if dt > 0 {
                let lateralJerk = (sample.lateral - previous.lateral) / dt
                if abs(lateralJerk) > settings.corneringAbruptJerkThreshold {
                    candidates.append((.corneringAbrupt, abs(lateralJerk)))
                }
            }
        }

        guard !candidates.isEmpty else { return nil }
        guard sample.timestamp - lastEventTimestamp >= settings.globalCooldown else { return nil }

        let eligible = candidates.filter { type, _ in
            let last = lastCategoryTimestamp[type] ?? -.infinity
            return sample.timestamp - last >= settings.perCategoryCooldown
        }
        guard let winner = eligible.max(by: { $0.0.priority < $1.0.priority }) else { return nil }

        lastEventTimestamp = sample.timestamp
        lastCategoryTimestamp[winner.0] = sample.timestamp
        return winner.0
    }
}
