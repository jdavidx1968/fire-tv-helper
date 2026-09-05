import SwiftUI

struct MonitoringView: View {
    @StateObject private var monitor = MotionMonitor()
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .medium
        return formatter
    }()

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if !monitor.isMotionAvailable {
                    Text("This device doesn't report motion data (accelerometer unavailable). Run on a physical iPhone to monitor driving.")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding()
                }

                HStack(spacing: 40) {
                    readout(title: "Forward/Back", value: monitor.currentLongitudinalG)
                    readout(title: "Left/Right", value: monitor.currentLateralG)
                }

                Button {
                    monitor.isMonitoring ? monitor.stop() : monitor.start()
                } label: {
                    Label(monitor.isMonitoring ? "Stop Monitoring" : "Start Monitoring",
                          systemImage: monitor.isMonitoring ? "stop.circle.fill" : "play.circle.fill")
                        .font(.title3.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
                .tint(monitor.isMonitoring ? .red : .green)
                .disabled(!monitor.isMotionAvailable)
                .padding(.horizontal)

                List {
                    Section("Recent Call-outs") {
                        if monitor.recentEvents.isEmpty {
                            Text("Nothing yet. Drive around and see what happens.")
                                .foregroundStyle(.secondary)
                        }
                        ForEach(monitor.recentEvents) { event in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(event.type.displayName)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text("\u{201C}\(event.phrase)\u{201D}")
                                Text(dateFormatter.string(from: event.timestamp))
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Backseat Driver")
        }
    }

    private func readout(title: String, value: Double) -> some View {
        VStack {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(String(format: "%.2f g", value))
                .font(.title2.monospacedDigit())
        }
    }
}

#Preview {
    MonitoringView()
}
