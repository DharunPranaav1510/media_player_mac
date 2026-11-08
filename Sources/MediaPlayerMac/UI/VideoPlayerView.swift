import SwiftUI
import AppKit
import PlayerKit

struct VideoPlayerView: View {
    @EnvironmentObject var model: AppModel
    @State private var lastPointer: CGPoint?

    var body: some View {
        ZStack {
            // Click layer: single click pauses, double click toggles full screen. Sits above the video.
            Color.black.opacity(0.001)
                .onTapGesture(count: 2) { model.toggleFullscreen() }
                .onTapGesture { model.togglePause(); model.pokeOSD() }

            if model.osdVisible || model.isPaused {
                VideoOSD().transition(.opacity)
            }
            if model.isBuffering {
                ProgressView().controlSize(.large).padding(24).glassSurface(cornerRadius: 20)
            }
        }
        .onContinuousHover { phase in
            // Only a real pointer move wakes the OSD; layout changes re-fire .active at the same spot.
            if case .active(let p) = phase, p != lastPointer {
                lastPointer = p
                model.pokeOSD()
            }
        }
        .onAppear { model.pokeOSD() }
        .animation(.easeOut(duration: 0.2), value: model.osdVisible)
        .ignoresSafeArea()
    }
}

struct VideoOSD: View {
    @EnvironmentObject var model: AppModel
    @State private var showSubs = false
    @State private var showAudio = false
    @State private var showAdjust = false

    var body: some View {
        VStack {
            // Top chip: back + title
            HStack(spacing: DS.Space.md) {
                IconButton(symbol: "chevron.left", size: 14, frame: 30, help: "Back to Library") { model.stop() }
                Text(model.currentItem?.title ?? model.mediaTitle).font(DS.Font.headline).lineLimit(1)
                if !model.videoInfo.isEmpty {
                    Text(model.videoInfo).font(DS.Font.caption).foregroundStyle(DS.Color.textSecondary)
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 6)
            .glassSurface(cornerRadius: 22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 84).padding(.top, 14)

            Spacer()

            // Bottom glass bar
            VStack(spacing: 4) {
                HStack(spacing: 8) {
                    TimeLabel(clock: model.clock, kind: .elapsed)
                    Scrubber(clock: model.clock, chapters: model.chapters) { model.seek(to: $0, exact: $1); model.pokeOSD() }
                    TimeLabel(clock: model.clock, kind: .remaining)
                }
                HStack(spacing: DS.Space.sm) {
                    HStack(spacing: 2) {
                        IconButton(symbol: "gobackward.10", size: 16, help: "Back 10s") { model.seek(by: -10) }
                        IconButton(symbol: model.isPaused ? "play.fill" : "pause.fill", size: 20, frame: 40, help: "Play / Pause") { model.togglePause() }
                            .contentTransition(.symbolEffect(.replace))
                        IconButton(symbol: "goforward.10", size: 16, help: "Forward 10s") { model.seek(by: 10) }
                    }
                    if model.queue.count > 1 {
                        IconButton(symbol: "backward.end.fill", size: 13, frame: 28, help: "Previous") { model.previous() }
                        IconButton(symbol: "forward.end.fill", size: 13, frame: 28, help: "Next") { model.next() }
                    }
                    VolumeControl(width: 80)
                    Spacer()
                    if !model.chapters.isEmpty { chapterMenu }
                    IconButton(symbol: "captions.bubble", size: 15, frame: 30, help: "Subtitles") { showSubs.toggle() }
                        .popover(isPresented: $showSubs, arrowEdge: .top) { SubtitlePopover() }
                    IconButton(symbol: "speaker.wave.2.bubble", size: 15, frame: 30, help: "Audio") { showAudio.toggle() }
                        .popover(isPresented: $showAudio, arrowEdge: .top) { AudioPopover() }
                    speedMenu
                    IconButton(symbol: "slider.horizontal.3", size: 15, frame: 30, help: "Video & Playback") { showAdjust.toggle() }
                        .popover(isPresented: $showAdjust, arrowEdge: .top) { VideoAdjustPopover() }
                    IconButton(symbol: "camera", size: 15, frame: 30, help: "Screenshot (S)") { model.screenshot() }
                    IconButton(symbol: "arrow.up.left.and.arrow.down.right", size: 14, frame: 30, help: "Full Screen (F)") { model.toggleFullscreen() }
                }
            }
            .padding(.horizontal, DS.Space.lg).padding(.vertical, DS.Space.sm + 2)
            .glassSurface(cornerRadius: 24)
            .shadow(color: .black.opacity(0.4), radius: 20, y: 8)
            .padding(.horizontal, DS.Space.xxl).padding(.bottom, DS.Space.xl)
        }
        .background(alignment: .bottom) {
            LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .top, endPoint: .bottom).frame(height: 220).allowsHitTesting(false)
        }
        .background(alignment: .top) {
            LinearGradient(colors: [.black.opacity(0.45), .clear], startPoint: .top, endPoint: .bottom).frame(height: 120).allowsHitTesting(false)
        }
    }

    private var chapterMenu: some View {
        Menu {
            ForEach(model.chapters) { c in
                Button { model.seekToChapter(c.id) } label: {
                    Text("\(c.id == model.currentChapter ? "✓ " : "")\(TimeFormat.clock(c.time))  \(c.title)")
                }
            }
        } label: { Image(systemName: "list.number").frame(width: 30, height: 30) }
            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help("Chapters")
    }

    private var speedMenu: some View {
        Menu {
            ForEach([0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0], id: \.self) { s in
                Button("\(s == model.speed ? "✓ " : "")\(String(format: "%g", s))×") { model.setSpeed(s) }
            }
        } label: {
            Text(String(format: "%g×", model.speed)).font(DS.Font.time).frame(minWidth: 34)
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help("Playback speed")
    }
}

// MARK: Popovers

struct SubtitlePopover: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.sm) {
            Text("Subtitles").font(DS.Font.headline)
            TrackRowButton(label: "Off", selected: model.selectedSubtitle == nil) { model.selectSubtitle(nil) }
            ForEach(model.subtitleTracks) { t in
                TrackRowButton(label: t.label, selected: t.selected) { model.selectSubtitle(t.id) }
            }
            Divider()
            Button { model.addSubtitleFile() } label: { Label("Add Subtitle File…", systemImage: "plus") }
            Stepper(value: Binding(get: { model.subDelay }, set: { model.mpv.setProperty("sub-delay", $0) }), in: -60...60, step: 0.1) {
                Text(String(format: "Delay  %+.1f s", model.subDelay)).font(DS.Font.time)
            }
            HStack {
                Text("Size")
                Slider(value: Binding(get: { UserDefaults.standard.object(forKey: "subSize") as? Double ?? 55 },
                                      set: { UserDefaults.standard.set($0, forKey: "subSize"); model.mpv.setProperty("sub-font-size", $0) }), in: 20...120)
            }
        }
        .padding(DS.Space.lg).frame(width: 320)
    }
}

struct AudioPopover: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.sm) {
            Text("Audio").font(DS.Font.headline)
            ForEach(model.audioTracks) { t in
                TrackRowButton(label: t.label, selected: t.selected) { model.selectAudio(t.id) }
            }
            if model.audioTracks.isEmpty { Text("No audio tracks").foregroundStyle(DS.Color.textSecondary) }
            Divider()
            Stepper(value: Binding(get: { model.audioDelay }, set: { model.mpv.setProperty("audio-delay", $0) }), in: -10...10, step: 0.05) {
                Text(String(format: "Delay  %+.2f s", model.audioDelay)).font(DS.Font.time)
            }
            Button { EQWindow.show() } label: { Label("Equalizer…", systemImage: "slider.vertical.3") }
            if !model.audioInfo.isEmpty { Text(model.audioInfo).font(DS.Font.caption).foregroundStyle(DS.Color.textSecondary) }
        }
        .padding(DS.Space.lg).frame(width: 320)
    }
}

struct VideoAdjustPopover: View {
    @EnvironmentObject var model: AppModel
    @State private var brightness = 0.0
    @State private var contrast = 0.0
    @State private var saturation = 0.0
    @State private var gamma = 0.0
    @State private var hue = 0.0

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.sm) {
            Text("Picture").font(DS.Font.headline)
            slider("Brightness", $brightness, "brightness")
            slider("Contrast", $contrast, "contrast")
            slider("Saturation", $saturation, "saturation")
            slider("Gamma", $gamma, "gamma")
            slider("Hue", $hue, "hue")
            Button("Reset") {
                [("brightness", $brightness), ("contrast", $contrast), ("saturation", $saturation), ("gamma", $gamma), ("hue", $hue)]
                    .forEach { model.setVideoAdjust($0.0, 0); $0.1.wrappedValue = 0 }
            }
            Divider()
            Picker("Aspect", selection: Binding(get: { "-1" }, set: { model.setAspect($0) })) {
                Text("Original").tag("-1"); Text("16:9").tag("16:9"); Text("4:3").tag("4:3")
                Text("21:9").tag("21:9"); Text("1:1").tag("1:1")
            }
            Picker("Rotate", selection: Binding(get: { 0.0 }, set: { model.rotate($0) })) {
                Text("0°").tag(0.0); Text("90°").tag(90.0); Text("180°").tag(180.0); Text("270°").tag(270.0)
            }
            Toggle("Loop file", isOn: Binding(get: { model.loopFile }, set: { _ in model.toggleLoopFile() }))
            HStack {
                Button("A–B Loop") { model.cycleABLoop() }
                Button("Frame ◀︎") { model.frameStep(back: true) }
                Button("Frame ▶︎") { model.frameStep(back: false) }
            }
            HStack {
                Button("Always on Top") { model.toggleAlwaysOnTop() }
                Button("Statistics") { model.toggleStats() }
            }
        }
        .padding(DS.Space.lg).frame(width: 300)
    }

    private func slider(_ label: String, _ value: Binding<Double>, _ prop: String) -> some View {
        HStack {
            Text(label).frame(width: 76, alignment: .leading)
            Slider(value: Binding(get: { value.wrappedValue }, set: { value.wrappedValue = $0; model.setVideoAdjust(prop, $0.rounded()) }), in: -100...100)
        }
    }
}

struct TrackRowButton: View {
    let label: String
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: "checkmark").opacity(selected ? 1 : 0).frame(width: 16)
                Text(label).lineLimit(1)
                Spacer()
            }
            .padding(.vertical, 4).padding(.horizontal, 6)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(hovering ? 0.1 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}

// MARK: Equalizer

enum EQWindow {
    private static var window: NSWindow?
    static func show() {
        if let w = window { w.makeKeyAndOrderFront(nil); return }
        let host = NSHostingController(rootView: EQView().environmentObject(AppModel.shared).preferredColorScheme(.dark))
        let w = NSWindow(contentViewController: host)
        w.title = "Equalizer"
        w.styleMask = [.titled, .closable]
        w.isReleasedWhenClosed = false
        w.center()
        window = w
        w.makeKeyAndOrderFront(nil)
    }
}

struct EQView: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        VStack(spacing: DS.Space.lg) {
            HStack {
                Text("Equalizer").font(DS.Font.title2)
                Spacer()
                Menu("Presets") {
                    ForEach(EQ.presets, id: \.name) { p in Button(p.name) { model.setEQ(p.gains) } }
                }.fixedSize()
            }
            HStack(alignment: .bottom, spacing: 14) {
                ForEach(0..<10, id: \.self) { i in
                    VStack(spacing: 6) {
                        Text(String(format: "%+.0f", model.eqGains[i])).font(DS.Font.caption).monospacedDigit()
                        Slider(value: Binding(get: { model.eqGains[i] }, set: { v in
                            var g = model.eqGains; g[i] = v; model.setEQ(g)
                        }), in: -12...12)
                        .frame(width: 130).rotationEffect(.degrees(-90)).frame(width: 28, height: 130)
                        Text(EQ.bands[i] >= 1000 ? "\(Int(EQ.bands[i] / 1000))k" : "\(Int(EQ.bands[i]))")
                            .font(DS.Font.caption).foregroundStyle(DS.Color.textSecondary)
                    }
                }
            }
            Text("Applies to audio in both music and video playback.").font(DS.Font.caption).foregroundStyle(DS.Color.textTertiary)
        }
        .padding(DS.Space.xl)
        .frame(width: 520)
    }
}
