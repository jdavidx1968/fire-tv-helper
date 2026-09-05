import SwiftUI

struct SettingsView: View {
    @ObservedObject private var settings = ThresholdSettings.shared
    @State private var showResetConfirmation = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Mount Orientation", selection: $settings.mountOrientation) {
                        ForEach(MountOrientation.allCases) { orientation in
                            Text(orientation.displayName).tag(orientation)
                        }
                    }
                    Toggle("Invert Forward/Back Axis", isOn: $settings.invertLongitudinalAxis)
                    Toggle("Invert Left/Right Axis", isOn: $settings.invertLateralAxis)
                } header: {
                    Text("Phone Mounting")
                } footer: {
                    Text("If speeding up gets announced as braking, or a left turn as a right turn, flip the matching axis.")
                }

                categorySection(
                    title: "Acceleration",
                    eventTypes: [.accelerationTooFast, .accelerationTooSlow]
                ) {
                    thresholdRow("Too Fast Above", value: $settings.accelerationTooFastThreshold, unit: "g", range: 0.05...1.0)
                    thresholdRow("Too Slow Below", value: $settings.accelerationTooSlowThreshold, unit: "g", range: 0...0.5)
                    thresholdRow("Accelerating Intent Above", value: $settings.accelerationIntentThreshold, unit: "g", range: 0...0.3)
                    thresholdRow("Sluggish Duration", value: $settings.accelerationSustainedDuration, unit: "s", range: 0.5...10)
                }

                categorySection(
                    title: "Braking (Deceleration)",
                    eventTypes: [.decelerationTooFast, .decelerationAbrupt]
                ) {
                    thresholdRow("Too Hard Above", value: $settings.decelerationTooFastThreshold, unit: "g", range: 0.05...1.0)
                    thresholdRow("Too Abrupt Above", value: $settings.decelerationAbruptJerkThreshold, unit: "g/s", range: 0.1...5.0)
                }

                categorySection(
                    title: "Cornering",
                    eventTypes: [.corneringTooFast, .corneringAbrupt]
                ) {
                    thresholdRow("Too Fast Above", value: $settings.corneringTooFastThreshold, unit: "g", range: 0.05...1.0)
                    thresholdRow("Too Abrupt Above", value: $settings.corneringAbruptJerkThreshold, unit: "g/s", range: 0.1...5.0)
                }

                Section("Call-out Frequency") {
                    thresholdRow("Global Cooldown", value: $settings.globalCooldown, unit: "s", range: 1...30)
                    thresholdRow("Per-Category Cooldown", value: $settings.perCategoryCooldown, unit: "s", range: 5...120)
                }

                Section {
                    Button("Reset to Defaults", role: .destructive) {
                        showResetConfirmation = true
                    }
                }
            }
            .navigationTitle("Thresholds")
            .confirmationDialog(
                "Reset all thresholds to their default values?",
                isPresented: $showResetConfirmation,
                titleVisibility: .visible
            ) {
                Button("Reset", role: .destructive) { settings.resetToDefaults() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    @ViewBuilder
    private func categorySection<Content: View>(
        title: String,
        eventTypes: [DrivingEventType],
        @ViewBuilder content: () -> Content
    ) -> some View {
        Section {
            content()
            ForEach(eventTypes) { type in
                Button {
                    SpeechAnnouncer.shared.speak(PhraseLibrary.randomPhrase(for: type))
                } label: {
                    Label("Preview: \(type.displayName)", systemImage: "speaker.wave.2.fill")
                }
            }
        } header: {
            Text(title)
        }
    }

    private func thresholdRow(_ label: String, value: Binding<Double>, unit: String, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading) {
            HStack {
                Text(label)
                Spacer()
                Text(String(format: "%.2f %@", value.wrappedValue, unit))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Slider(value: value, in: range)
        }
    }
}

#Preview {
    SettingsView()
}
