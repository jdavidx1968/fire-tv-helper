import Foundation

/// Five snarky utterances per driving event, randomly selected when a threshold is crossed.
enum PhraseLibrary {
    static let phrases: [DrivingEventType: [String]] = [
        .accelerationTooFast: [
            "Whoa... where's the fire, Andretti?",
            "Easy on the rocket boosters, Maverick.",
            "This isn't a drag strip, chief.",
            "Save some horsepower for the highway, speed racer.",
            "Pump the brakes on the enthusiasm, Vin Diesel."
        ],
        .accelerationTooSlow: [
            "Move it, grandma, while the rest of us are still young.",
            "Is the gas pedal optional today?",
            "Any day now... we've got places to be.",
            "I've seen glaciers merge faster than this.",
            "Pick a decade, we'll wait."
        ],
        .decelerationTooFast: [
            "Brakes, not anchors, buddy.",
            "We're stopping a car, not landing a plane.",
            "Ease up before we leave skid marks in the driveway.",
            "Was that a red light or a bug on the windshield?",
            "My coffee just filed a restraining order against you."
        ],
        .decelerationAbrupt: [
            "Whiplash city! Warn a passenger next time.",
            "That brake pedal is not a panic button.",
            "Smooth stops exist, look into them.",
            "My neck just met the headrest at full speed.",
            "Was there a deer, or just a change of heart?"
        ],
        .corneringTooFast: [
            "This isn't the N\u{00FC}rburgring, slow it down.",
            "We're cornering, not racing rally stage six.",
            "Lean out the window if you want to feel like a fighter jet somewhere else.",
            "Tires are squealing louder than I am right now.",
            "Take the turn, don't audition for a stunt show."
        ],
        .corneringAbrupt: [
            "Whoa, was that a corner or an ambush?",
            "A little warning before the swerve would be nice.",
            "My stomach is still back at the last lane.",
            "Smooth inputs, please, this isn't bumper cars.",
            "Was that a squirrel or just your driving style?"
        ]
    ]

    /// Returns a random phrase for the given event, avoiding an immediate repeat when possible.
    static func randomPhrase(for type: DrivingEventType, avoiding lastPhrase: String? = nil) -> String {
        guard let options = phrases[type], !options.isEmpty else { return "" }
        if let lastPhrase, options.count > 1 {
            let filtered = options.filter { $0 != lastPhrase }
            return filtered.randomElement() ?? options.randomElement()!
        }
        return options.randomElement()!
    }
}
