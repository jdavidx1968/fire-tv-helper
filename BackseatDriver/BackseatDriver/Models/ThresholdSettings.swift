import Foundation
import Combine

/// How the phone is mounted in the vehicle, so accelerometer axes can be mapped
/// to "forward/back" (longitudinal) and "left/right" (lateral) motion.
enum MountOrientation: String, CaseIterable, Codable, Identifiable {
    case portrait
    case landscape

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .portrait: return "Portrait (mounted upright)"
        case .landscape: return "Landscape (mounted on its side)"
        }
    }
}

/// All user-configurable thresholds and behavior for the driving monitor.
/// Persisted to UserDefaults as a single JSON blob.
final class ThresholdSettings: ObservableObject {
    static let shared = ThresholdSettings()

    private static let storageKey = "com.backseatdriver.thresholdSettings.v1"

    // MARK: Acceleration (g)

    /// Forward acceleration above this is called out as "too fast".
    @Published var accelerationTooFastThreshold: Double = 0.30
    /// While the driver is clearly trying to speed up, sustained acceleration below
    /// this is called out as "too slow" (sluggish merges, timid on-ramps, etc.).
    @Published var accelerationTooSlowThreshold: Double = 0.05
    /// Minimum forward acceleration that counts as "trying to accelerate" at all.
    /// Keeps cruising at a steady speed from being flagged as "too slow".
    @Published var accelerationIntentThreshold: Double = 0.02
    /// How long sluggish acceleration must persist before it's flagged (seconds).
    @Published var accelerationSustainedDuration: Double = 3.0

    // MARK: Deceleration / braking (g and g/s)

    /// Braking force above this magnitude is called out as "too hard".
    @Published var decelerationTooFastThreshold: Double = 0.35
    /// Rate of change of braking force above this is called out as "too abrupt"
    /// (a sudden stab at the brakes, regardless of how hard it ends up being).
    @Published var decelerationAbruptJerkThreshold: Double = 1.2

    // MARK: Cornering (g and g/s)

    /// Lateral (sideways) force above this magnitude is called out as "too fast".
    @Published var corneringTooFastThreshold: Double = 0.30
    /// Rate of change of lateral force above this is called out as "too abrupt"
    /// (a sudden swerve).
    @Published var corneringAbruptJerkThreshold: Double = 1.2

    // MARK: General behavior

    /// Minimum time between any two spoken call-outs, regardless of category (seconds).
    @Published var globalCooldown: Double = 6.0
    /// Minimum time before the same category of call-out can repeat (seconds).
    @Published var perCategoryCooldown: Double = 15.0
    /// How the phone is physically mounted in the vehicle.
    @Published var mountOrientation: MountOrientation = .portrait
    /// Flip the sign of the detected forward/back axis (use if speeding up reads as braking).
    @Published var invertLongitudinalAxis: Bool = false
    /// Flip the sign of the detected left/right axis (use if left turns read as right turns).
    @Published var invertLateralAxis: Bool = false

    private var cancellables = Set<AnyCancellable>()
    private var isLoading = false

    private init() {
        load()
        objectWillChange
            .dropFirst()
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { [weak self] _ in self?.save() }
            .store(in: &cancellables)
    }

    func resetToDefaults() {
        accelerationTooFastThreshold = 0.30
        accelerationTooSlowThreshold = 0.05
        accelerationIntentThreshold = 0.02
        accelerationSustainedDuration = 3.0
        decelerationTooFastThreshold = 0.35
        decelerationAbruptJerkThreshold = 1.2
        corneringTooFastThreshold = 0.30
        corneringAbruptJerkThreshold = 1.2
        globalCooldown = 6.0
        perCategoryCooldown = 15.0
        mountOrientation = .portrait
        invertLongitudinalAxis = false
        invertLateralAxis = false
    }

    private struct Snapshot: Codable {
        var accelerationTooFastThreshold: Double
        var accelerationTooSlowThreshold: Double
        var accelerationIntentThreshold: Double
        var accelerationSustainedDuration: Double
        var decelerationTooFastThreshold: Double
        var decelerationAbruptJerkThreshold: Double
        var corneringTooFastThreshold: Double
        var corneringAbruptJerkThreshold: Double
        var globalCooldown: Double
        var perCategoryCooldown: Double
        var mountOrientation: MountOrientation
        var invertLongitudinalAxis: Bool
        var invertLateralAxis: Bool
    }

    private func save() {
        guard !isLoading else { return }
        let snapshot = Snapshot(
            accelerationTooFastThreshold: accelerationTooFastThreshold,
            accelerationTooSlowThreshold: accelerationTooSlowThreshold,
            accelerationIntentThreshold: accelerationIntentThreshold,
            accelerationSustainedDuration: accelerationSustainedDuration,
            decelerationTooFastThreshold: decelerationTooFastThreshold,
            decelerationAbruptJerkThreshold: decelerationAbruptJerkThreshold,
            corneringTooFastThreshold: corneringTooFastThreshold,
            corneringAbruptJerkThreshold: corneringAbruptJerkThreshold,
            globalCooldown: globalCooldown,
            perCategoryCooldown: perCategoryCooldown,
            mountOrientation: mountOrientation,
            invertLongitudinalAxis: invertLongitudinalAxis,
            invertLateralAxis: invertLateralAxis
        )
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        UserDefaults.standard.set(data, forKey: Self.storageKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: Self.storageKey),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        isLoading = true
        accelerationTooFastThreshold = snapshot.accelerationTooFastThreshold
        accelerationTooSlowThreshold = snapshot.accelerationTooSlowThreshold
        accelerationIntentThreshold = snapshot.accelerationIntentThreshold
        accelerationSustainedDuration = snapshot.accelerationSustainedDuration
        decelerationTooFastThreshold = snapshot.decelerationTooFastThreshold
        decelerationAbruptJerkThreshold = snapshot.decelerationAbruptJerkThreshold
        corneringTooFastThreshold = snapshot.corneringTooFastThreshold
        corneringAbruptJerkThreshold = snapshot.corneringAbruptJerkThreshold
        globalCooldown = snapshot.globalCooldown
        perCategoryCooldown = snapshot.perCategoryCooldown
        mountOrientation = snapshot.mountOrientation
        invertLongitudinalAxis = snapshot.invertLongitudinalAxis
        invertLateralAxis = snapshot.invertLateralAxis
        isLoading = false
    }
}
