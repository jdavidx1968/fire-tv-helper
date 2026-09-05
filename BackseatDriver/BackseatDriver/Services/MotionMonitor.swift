import Foundation
import CoreMotion
import Combine

/// Reads the device's accelerometer via CoreMotion, resolves it into vehicle-relative
/// longitudinal/lateral axes based on the configured mount orientation, runs it through
/// `DrivingAnalyzer`, and speaks a phrase whenever an event fires.
final class MotionMonitor: ObservableObject {
    @Published private(set) var isMonitoring = false
    @Published private(set) var currentLongitudinalG: Double = 0
    @Published private(set) var currentLateralG: Double = 0
    @Published private(set) var recentEvents: [DrivingEvent] = []

    private let motionManager = CMMotionManager()
    private let settings: ThresholdSettings
    private let speech: SpeechAnnouncer
    private lazy var analyzer = DrivingAnalyzer(settings: settings)

    private var lastSpokenPhrase: [DrivingEventType: String] = [:]

    static let updateInterval: TimeInterval = 1.0 / 30.0
    private static let maxLoggedEvents = 25

    init(settings: ThresholdSettings = .shared, speech: SpeechAnnouncer = .shared) {
        self.settings = settings
        self.speech = speech
    }

    var isMotionAvailable: Bool {
        motionManager.isDeviceMotionAvailable
    }

    func start() {
        guard !isMonitoring, motionManager.isDeviceMotionAvailable else { return }
        analyzer.reset()
        motionManager.deviceMotionUpdateInterval = Self.updateInterval
        motionManager.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            self.handle(motion)
        }
        isMonitoring = true
    }

    func stop() {
        motionManager.stopDeviceMotionUpdates()
        isMonitoring = false
    }

    private func handle(_ motion: CMDeviceMotion) {
        let acceleration = motion.userAcceleration

        // Map the device's raw axes to vehicle-relative forward/back and left/right,
        // based on how the phone is mounted.
        var longitudinal: Double
        var lateral: Double
        switch settings.mountOrientation {
        case .portrait:
            longitudinal = acceleration.y
            lateral = acceleration.x
        case .landscape:
            longitudinal = acceleration.x
            lateral = -acceleration.y
        }
        if settings.invertLongitudinalAxis { longitudinal = -longitudinal }
        if settings.invertLateralAxis { lateral = -lateral }

        currentLongitudinalG = longitudinal
        currentLateralG = lateral

        let sample = MotionSample(timestamp: motion.timestamp, longitudinal: longitudinal, lateral: lateral)
        guard let eventType = analyzer.process(sample) else { return }

        let phrase = PhraseLibrary.randomPhrase(for: eventType, avoiding: lastSpokenPhrase[eventType])
        lastSpokenPhrase[eventType] = phrase
        speech.speak(phrase)

        let event = DrivingEvent(
            type: eventType,
            phrase: phrase,
            timestamp: Date(),
            measuredValue: eventType == .corneringTooFast || eventType == .corneringAbrupt ? lateral : longitudinal
        )
        recentEvents.insert(event, at: 0)
        if recentEvents.count > Self.maxLoggedEvents {
            recentEvents.removeLast(recentEvents.count - Self.maxLoggedEvents)
        }
    }
}
