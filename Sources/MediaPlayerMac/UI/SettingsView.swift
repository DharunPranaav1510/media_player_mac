import SwiftUI
import AppKit

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var library: LibraryStore
    @ObservedObject private var cinemaLink = CinemaLinkController.shared

    @AppStorage("audioExclusive") private var exclusive = false
    @AppStorage("matchSampleRate") private var matchRate = false
    @AppStorage("replayGain") private var replayGain = "no"
    @AppStorage("replayGainPreamp") private var preamp = 0.0
    @AppStorage("gaplessMode") private var gapless = "weak"
    @AppStorage("audioDevice") private var device = "auto"
    @AppStorage("hwdec") private var hwdec = true
    @AppStorage("subSize") private var subSize = 55.0
    @AppStorage("deband") private var deband = false
    @AppStorage("displayResample") private var displayResample = false
    @AppStorage("interpolation") private var interpolation = false

    var body: some View {
        TabView {
            audio.tabItem { Label("Audio", systemImage: "hifispeaker") }
            video.tabItem { Label("Video", systemImage: "film") }
            libraryTab.tabItem { Label("Library", systemImage: "folder") }
            cinemaLinkTab.tabItem { Label("CinemaLink", systemImage: "iphone.and.arrow.forward") }
            keys.tabItem { Label("Keys", systemImage: "keyboard") }
        }
        .frame(width: 560, height: 480)
        .onAppear { model.refreshAudioDevices() }
        .onChange(of: exclusive) { _, _ in model.applySettings() }
        .onChange(of: matchRate) { _, _ in model.applySettings() }
        .onChange(of: replayGain) { _, _ in model.applySettings() }
        .onChange(of: preamp) { _, _ in model.applySettings() }
        .onChange(of: gapless) { _, _ in model.applySettings() }
        .onChange(of: device) { _, _ in model.applySettings() }
        .onChange(of: hwdec) { _, _ in model.applySettings() }
        .onChange(of: subSize) { _, _ in model.applySettings() }
        .onChange(of: deband) { _, _ in model.applySettings() }
        .onChange(of: displayResample) { _, _ in model.applySettings() }
        .onChange(of: interpolation) { _, _ in model.applySettings() }
    }

    private var audio: some View {
        Form {
            Picker("Output device", selection: $device) {
                ForEach(model.audioDevices, id: \.id) { Text($0.name).tag($0.id) }
            }
            Toggle("Exclusive mode (hog the device)", isOn: $exclusive)
            Toggle("Match device sample rate to track", isOn: $matchRate)
            Text("Exclusive mode and rate matching use mpv's CoreAudio output. A dedicated bit-perfect engine is planned; see docs/ROADMAP.md.")
                .font(.caption).foregroundStyle(.secondary)
            Picker("Volume normalisation", selection: $replayGain) {
                Text("Off").tag("no"); Text("Track gain").tag("track"); Text("Album gain").tag("album")
            }
            HStack { Text("Pre-amp"); Slider(value: $preamp, in: -12...12); Text(String(format: "%+.0f dB", preamp)).monospacedDigit() }
            Picker("Gapless", selection: $gapless) {
                Text("Weak (reopen device on format change)").tag("weak")
                Text("Always (keep device open, may resample)").tag("yes")
                Text("Off").tag("no")
            }
            Button("Open Equalizer…") { EQWindow.show() }
        }
        .formStyle(.grouped).padding()
    }

    private var video: some View {
        Form {
            Toggle("Hardware decoding (VideoToolbox)", isOn: $hwdec)
            Toggle("Smooth motion (display-resample)", isOn: $displayResample)
            Toggle("Frame interpolation", isOn: $interpolation)
            Toggle("Debanding", isOn: $deband)
            HStack { Text("Subtitle size"); Slider(value: $subSize, in: 20...120) }
        }
        .formStyle(.grouped).padding()
    }

    private var libraryTab: some View {
        Form {
            Section("Folders") {
                ForEach(library.roots, id: \.self) { root in
                    HStack { Text(root).lineLimit(1).truncationMode(.middle); Spacer()
                        Button("Remove") { library.removeRoot(root) } }
                }
                Button("Add Folder…") { OpenPanels.addLibraryFolder(model) }
                Button("Rescan Now") { library.rescan() }.disabled(library.isScanning)
            }
            Section { Text("\(library.tracks.count) tracks · \(library.albums.count) albums · \(library.videos.count) videos") }
        }
        .formStyle(.grouped).padding()
    }

    private var cinemaLinkTab: some View {
        Form {
            Section {
                Toggle("Enable CinemaLink remote", isOn: Binding(
                    get: { cinemaLink.isRunning || CinemaLinkAuth.isEnabled },
                    set: { on in
                        if on { cinemaLink.start() } else { cinemaLink.stop(disable: true) }
                    }
                ))
                Text("iPhone/iPad on the same Wi‑Fi can control play, pause, and seek. Video stays on this Mac → HDMI. Do not port-forward or expose this to the internet.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if cinemaLink.isRunning || CinemaLinkAuth.isEnabled {
                Section("Pairing token") {
                    Text(cinemaLink.pairingToken.isEmpty ? CinemaLinkAuth.ensureToken() : cinemaLink.pairingToken)
                        .font(.system(.body, design: .monospaced))
                        .textSelection(.enabled)
                    HStack {
                        Button("Copy Token") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(
                                cinemaLink.pairingToken.isEmpty ? CinemaLinkAuth.ensureToken() : cinemaLink.pairingToken,
                                forType: .string
                            )
                        }
                        Button("Regenerate") { cinemaLink.regenerateToken() }
                    }
                    Text("Enter this token once in the remote web page. QR pairing comes in a later phase.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("Open on phone") {
                    if cinemaLink.lanURLs.isEmpty {
                        Text("http://127.0.0.1:\(CinemaLinkAuth.port)/ (local only — LAN address appears when a Wi‑Fi interface is up)")
                            .font(.caption).foregroundStyle(.secondary)
                    } else {
                        ForEach(cinemaLink.lanURLs, id: \.self) { url in
                            Text(url).font(.system(.body, design: .monospaced)).textSelection(.enabled)
                        }
                    }
                    if let err = cinemaLink.lastError {
                        Text(err).foregroundStyle(.red).font(.caption)
                    }
                }
            }
        }
        .formStyle(.grouped).padding()
        .onAppear { cinemaLink.refreshFromDefaults() }
    }

    private var keys: some View {
        Form {
            ForEach([
                ("Space", "Play / pause"), ("← / →", "Seek 5 s (⇧ 30 s)"), ("↑ / ↓", "Volume"), ("F", "Full screen"),
                ("M", "Mute"), ("S", "Screenshot"), ("C / A", "Cycle subtitle / audio track"), ("[ ] \\", "Speed down / up / reset"),
                (", .", "Frame step"), ("Z / X", "Subtitle delay −/+ 0.1 s"), ("N / P", "Next / previous"), ("L", "Loop"),
                ("I", "Statistics"), ("⌘O", "Open"),
            ], id: \.0) { k in
                HStack { Text(k.0).font(.system(.body, design: .monospaced)); Spacer(); Text(k.1).foregroundStyle(.secondary) }
            }
        }
        .formStyle(.grouped).padding()
    }
}
