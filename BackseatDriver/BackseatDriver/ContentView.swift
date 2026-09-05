import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            MonitoringView()
                .tabItem { Label("Monitor", systemImage: "car.fill") }

            SettingsView()
                .tabItem { Label("Thresholds", systemImage: "slider.horizontal.3") }
        }
    }
}

#Preview {
    ContentView()
}
