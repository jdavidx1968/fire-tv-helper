# Backseat Driver

An iOS app that plays the part of a sarcastic backseat driver: it watches how the
car is being driven and speaks up out loud whenever acceleration, braking, or
cornering goes outside thresholds you configure.

## How it works

`BackseatDriver` uses the phone's accelerometer (via `CoreMotion`'s
`CMMotionManager.startDeviceMotionUpdates`) to read gravity-compensated
acceleration ~30 times a second. Each sample is resolved into two axes relative
to the vehicle:

- **Longitudinal** — forward (speeding up) / backward (braking)
- **Lateral** — left / right (cornering)

which axis of the raw device reading it uses depends on the "Mount Orientation"
setting (Portrait or Landscape), with invert toggles in case a particular mount
reads the axes backwards. `DrivingAnalyzer` (a small, dependency-free class) then
evaluates six conditions against your configured thresholds:

| Category | Condition | Signal |
|---|---|---|
| Acceleration too fast | forward accel exceeds threshold | instantaneous |
| Acceleration too slow | driver is trying to speed up but stays below threshold for a sustained duration | windowed |
| Braking too hard | backward accel magnitude exceeds threshold | instantaneous |
| Braking too abrupt | rate of change of backward accel (jerk) exceeds threshold | derivative |
| Cornering too fast | lateral accel magnitude exceeds threshold | instantaneous |
| Cornering too abrupt | rate of change of lateral accel (jerk) exceeds threshold | derivative |

When a condition fires (subject to a global cooldown and a per-category
cooldown, both configurable, so it doesn't nag nonstop), `MotionMonitor` picks a
random phrase for that category from `PhraseLibrary` (avoiding an immediate
repeat of the last one used) and speaks it with `AVSpeechSynthesizer`. Each of
the six categories ships with five phrases.

All thresholds, cooldowns, and mount settings live in `ThresholdSettings`, an
`ObservableObject` persisted to `UserDefaults`, editable from the Settings tab.

## Project structure

```
BackseatDriver.xcodeproj/       Xcode project
BackseatDriver/
  BackseatDriverApp.swift       App entry point
  ContentView.swift             Tab container (Monitor / Thresholds)
  Models/
    DrivingEvent.swift          Event type enum + logged event struct
    ThresholdSettings.swift     Configurable thresholds, persisted
  Services/
    DrivingAnalyzer.swift       Pure threshold/jerk/cooldown logic (no CoreMotion)
    MotionMonitor.swift         CoreMotion plumbing, feeds DrivingAnalyzer
    SpeechAnnouncer.swift       AVSpeechSynthesizer wrapper
    PhraseLibrary.swift         5 phrases x 6 categories
  Views/
    MonitoringView.swift        Start/stop, live readouts, event log
    SettingsView.swift          Threshold sliders, mount config, phrase preview
  Info.plist
  Assets.xcassets
```

## Building and testing

Open `BackseatDriver.xcodeproj` in Xcode (15+), set your development team under
Signing & Capabilities, and run on a **physical iPhone** — the Simulator does
not produce real accelerometer data, so driving events will never fire there.
From the Settings tab you can tap "Preview" next to each category to hear a
random phrase for it without having to actually trigger the threshold, which
is the fastest way to sanity-check the phrases and volume from your pocket
before driving.

This app was authored in a Linux-only environment with no access to Xcode or
an iOS simulator/device, so it has not been compiled or run. The project file
was hand-written to match Xcode's format; double-check it opens cleanly and
build once before relying on it. Mount your phone securely and never interact
with it while driving — only the driver's own judgment should decide when
it's safe to look at or touch the phone.
