import Foundation

/// A single kind of out-of-threshold driving behavior that the app can call out.
enum DrivingEventType: String, CaseIterable, Codable, Identifiable {
    case accelerationTooFast
    case accelerationTooSlow
    case decelerationTooFast
    case decelerationAbrupt
    case corneringTooFast
    case corneringAbrupt

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .accelerationTooFast: return "Acceleration — Too Fast"
        case .accelerationTooSlow: return "Acceleration — Too Slow"
        case .decelerationTooFast: return "Braking — Too Hard"
        case .decelerationAbrupt: return "Braking — Too Abrupt"
        case .corneringTooFast: return "Cornering — Too Fast"
        case .corneringAbrupt: return "Cornering — Too Abrupt"
        }
    }

    /// Higher priority events win when more than one condition fires at the same instant.
    var priority: Int {
        switch self {
        case .decelerationAbrupt: return 5
        case .corneringAbrupt: return 4
        case .decelerationTooFast: return 3
        case .corneringTooFast: return 2
        case .accelerationTooFast: return 1
        case .accelerationTooSlow: return 0
        }
    }
}

/// A logged occurrence of a driving event, paired with the phrase that was spoken for it.
struct DrivingEvent: Identifiable, Equatable {
    let id = UUID()
    let type: DrivingEventType
    let phrase: String
    let timestamp: Date
    let measuredValue: Double
}
