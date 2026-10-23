import SwiftUI
import PlayerKit

/// Slim seekable scrubber. Observes only the clock, so the rest of the UI doesn't redraw per tick.
struct Scrubber: View {
    @ObservedObject var clock: PlaybackClock
    let chapters: [MPVChapter]
    var height: CGFloat = 4
    var tint: Color = .white
    let onSeek: (Double, Bool) -> Void

    @State private var dragging = false
    @State private var dragValue = 0.0
    @State private var hovering = false

    var body: some View {
        GeometryReader { geo in
            let duration = max(clock.duration, 0.001)
            let value = dragging ? dragValue : clock.position
            let frac = min(max(value / duration, 0), 1)
            let h = hovering || dragging ? height * 2 : height
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.18)).frame(height: h)
                if clock.cacheAhead > clock.position {
                    Capsule().fill(.white.opacity(0.14))
                        .frame(width: geo.size.width * min(1, clock.cacheAhead / duration), height: h)
                }
                Capsule().fill(tint).frame(width: geo.size.width * frac, height: h)
                ForEach(chapters) { c in
                    if c.time > 0 && c.time < duration {
                        Rectangle().fill(.black.opacity(0.55)).frame(width: 2, height: h)
                            .offset(x: geo.size.width * c.time / duration - 1)
                    }
                }
                Circle().fill(tint).frame(width: 12, height: 12)
                    .offset(x: geo.size.width * frac - 6)
                    .opacity(hovering || dragging ? 1 : 0)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .animation(DS.Motion.hover, value: hovering)
            .onHover { hovering = $0 }
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { g in
                    dragging = true
                    dragValue = min(max(g.location.x / geo.size.width, 0), 1) * duration
                    onSeek(dragValue, false)
                }
                .onEnded { g in
                    let v = min(max(g.location.x / geo.size.width, 0), 1) * duration
                    dragging = false
                    onSeek(v, true)
                })
        }
        .frame(height: 24)
        .accessibilityElement()
        .accessibilityLabel("Seek")
        .accessibilityValue("\(TimeFormat.clock(clock.position)) of \(TimeFormat.clock(clock.duration))")
        .accessibilityAdjustableAction { dir in
            onSeek(clock.position + (dir == .increment ? 10 : -10), true)
        }
    }
}

struct TimeLabel: View {
    @ObservedObject var clock: PlaybackClock
    enum Kind { case elapsed, remaining }
    let kind: Kind
    var body: some View {
        Text(kind == .elapsed ? TimeFormat.clock(clock.position) : "-" + TimeFormat.clock(max(0, clock.duration - clock.position)))
            .font(DS.Font.time).foregroundStyle(DS.Color.textSecondary)
            .frame(minWidth: 44, alignment: kind == .elapsed ? .trailing : .leading)
    }
}

struct VolumeControl: View {
    @EnvironmentObject var model: AppModel
    var width: CGFloat = 90
    var body: some View {
        HStack(spacing: 6) {
            IconButton(symbol: symbol, size: 14, frame: 26, help: model.isMuted ? "Unmute" : "Mute") { model.toggleMute() }
                .contentTransition(.symbolEffect(.replace))
            Slider(value: Binding(get: { model.isMuted ? 0 : model.volume }, set: { model.setVolume($0) }), in: 0...130)
                .frame(width: width).controlSize(.small)
                .accessibilityLabel("Volume")
        }
    }
    private var symbol: String {
        if model.isMuted || model.volume == 0 { return "speaker.slash.fill" }
        return model.volume < 34 ? "speaker.wave.1.fill" : model.volume < 67 ? "speaker.wave.2.fill" : "speaker.wave.3.fill"
    }
}

struct NowPlayingBar: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        HStack(spacing: DS.Space.lg) {
            Button { withAnimation(DS.Motion.hero) { model.showHero = true } } label: {
                HStack(spacing: DS.Space.md) {
                    ArtworkView(trackPath: model.currentItem?.track?.path, maxPixel: 120, cornerRadius: 6).frame(width: 46, height: 46)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.currentItem?.title ?? model.mediaTitle).font(DS.Font.body.weight(.semibold)).lineLimit(1)
                        Text(subtitle).font(DS.Font.caption).foregroundStyle(DS.Color.textSecondary).lineLimit(1)
                    }
                    .frame(maxWidth: 220, alignment: .leading)
                }
            }
            .buttonStyle(.plain).help("Open Now Playing")

            Spacer(minLength: 0)

            VStack(spacing: 2) {
                HStack(spacing: DS.Space.sm) {
                    IconButton(symbol: "backward.fill", size: 14, help: "Previous") { model.previous() }
                    IconButton(symbol: model.isPaused ? "play.fill" : "pause.fill", size: 20, frame: 40, help: "Play / Pause") { model.togglePause() }
                        .contentTransition(.symbolEffect(.replace))
                    IconButton(symbol: "forward.fill", size: 14, help: "Next") { model.next() }
                }
                HStack(spacing: 8) {
                    TimeLabel(clock: model.clock, kind: .elapsed)
                    Scrubber(clock: model.clock, chapters: [], tint: model.heroAccent.map(Color.init(nsColor:)) ?? .white) { t, exact in
                        model.seek(to: t, exact: exact)
                    }
                    .frame(width: 340)
                    TimeLabel(clock: model.clock, kind: .remaining)
                }
            }

            Spacer(minLength: 0)

            if let t = model.currentItem?.track { FormatBadge(text: t.formatBadge, hiRes: t.isHiRes) }
            VolumeControl()
            IconButton(symbol: "slider.horizontal.3", size: 14, frame: 28, help: "Equalizer") { EQWindow.show() }
            IconButton(symbol: "list.bullet", size: 14, frame: 28, help: "Queue") { model.showQueue.toggle() }
        }
        .padding(.horizontal, DS.Space.lg).padding(.vertical, DS.Space.sm + 2)
        .glassSurface(cornerRadius: 22)
        .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
    }

    private var subtitle: String {
        let item = model.currentItem
        return [item?.artist, item?.album].compactMap { $0 }.joined(separator: " — ")
    }
}

struct QueueView: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Queue").font(DS.Font.title2)
                Spacer()
                Text("\(model.queue.count)").foregroundStyle(DS.Color.textSecondary)
            }.padding(DS.Space.lg)
            if model.queue.isEmpty {
                Spacer()
                Text("Nothing queued").foregroundStyle(DS.Color.textTertiary).frame(maxWidth: .infinity)
                Spacer()
            } else {
                ScrollViewReader { proxy in
                    List(Array(model.queue.enumerated()), id: \.element.id) { i, item in
                        HStack(spacing: 10) {
                            if i == model.queueIndex {
                                Image(systemName: "speaker.wave.2.fill").foregroundStyle(DS.Color.signalHiRes).frame(width: 18)
                            } else {
                                Text("\(i + 1)").font(DS.Font.time).foregroundStyle(DS.Color.textTertiary).frame(width: 18)
                            }
                            VStack(alignment: .leading) {
                                Text(item.title).lineLimit(1)
                                    .foregroundStyle(i == model.queueIndex ? DS.Color.signalHiRes : DS.Color.textPrimary)
                                if let a = item.artist { Text(a).font(DS.Font.caption).foregroundStyle(DS.Color.textSecondary).lineLimit(1) }
                            }
                        }
                        .id(item.id)
                        .contentShape(Rectangle())
                        .onTapGesture(count: 2) { model.jump(to: i) }
                    }
                    .listStyle(.plain)
                    .onChange(of: model.queueIndex) { _, new in
                        if model.queue.indices.contains(new) { withAnimation { proxy.scrollTo(model.queue[new].id, anchor: .center) } }
                    }
                }
            }
        }
    }
}

// MARK: Now Playing hero

struct NowPlayingHero: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let accent = model.heroAccent.map(Color.init(nsColor:)) ?? DS.Color.signalHiRes
        ZStack {
            DS.Color.bgBase
            if let art = model.currentArtwork {
                Image(nsImage: art).resizable().aspectRatio(contentMode: .fill)
                    .blur(radius: 90).opacity(0.55).scaleEffect(1.4).clipped()
            }
            LinearGradient(colors: [accent.opacity(0.35), .clear, .black.opacity(0.5)], startPoint: .top, endPoint: .bottom)

            HStack(alignment: .center, spacing: 56) {
                VStack(alignment: .leading, spacing: DS.Space.lg) {
                    Group {
                        if let art = model.currentArtwork {
                            Image(nsImage: art).resizable().aspectRatio(contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: DS.Radius.md, style: .continuous))
                        } else {
                            ArtworkView(trackPath: nil, cornerRadius: DS.Radius.md)
                        }
                    }
                    .frame(maxWidth: 440, maxHeight: 440)
                    .shadow(color: .black.opacity(0.6), radius: 40, y: 20)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(model.currentItem?.title ?? "").font(DS.Font.title1).lineLimit(2)
                        Text([model.currentItem?.artist, model.currentItem?.album].compactMap { $0 }.joined(separator: " — "))
                            .font(DS.Font.headline).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
                    }
                    HStack(spacing: 8) {
                        TimeLabel(clock: model.clock, kind: .elapsed)
                        Scrubber(clock: model.clock, chapters: [], height: 5, tint: .white) { model.seek(to: $0, exact: $1) }
                        TimeLabel(clock: model.clock, kind: .remaining)
                    }
                    .frame(maxWidth: 440)
                    HStack(spacing: DS.Space.xl) {
                        IconButton(symbol: "backward.fill", size: 22, frame: 44, help: "Previous") { model.previous() }
                        IconButton(symbol: model.isPaused ? "play.fill" : "pause.fill", size: 30, frame: 60, help: "Play / Pause") { model.togglePause() }
                            .contentTransition(.symbolEffect(.replace))
                        IconButton(symbol: "forward.fill", size: 22, frame: 44, help: "Next") { model.next() }
                    }
                    .frame(maxWidth: 440)
                    SignalPathCard()
                        .frame(maxWidth: 440)
                }
                .frame(maxWidth: 440)

                LyricsPanel(lyrics: model.lyrics, clock: model.clock)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.horizontal, 64).padding(.vertical, 56)

            VStack {
                HStack {
                    IconButton(symbol: "chevron.down", size: 16, frame: 36, help: "Close") { withAnimation(DS.Motion.hero) { model.showHero = false } }
                        .glassSurface(cornerRadius: 18)
                    Spacer()
                }
                Spacer()
            }
            .padding(.leading, 84).padding(.top, 14)
        }
        .ignoresSafeArea()
    }
}

struct LyricsPanel: View {
    let lyrics: LRC?
    @ObservedObject var clock: PlaybackClock

    var body: some View {
        if let lyrics {
            let active = lyrics.activeIndex(at: clock.position)
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        Color.clear.frame(height: 160)
                        ForEach(Array(lyrics.lines.enumerated()), id: \.offset) { i, line in
                            Text(line.text.isEmpty ? "♪" : line.text)
                                .font(.system(size: 28, weight: i == active ? .semibold : .regular))
                                .foregroundStyle(.white.opacity(i == active ? 1 : 0.35))
                                .scaleEffect(i == active ? 1 : 0.96, anchor: .leading)
                                .animation(DS.Motion.view, value: active)
                                .id(i)
                                .onTapGesture { AppModel.shared.seek(to: line.time) }
                        }
                        Color.clear.frame(height: 240)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .onChange(of: active) { _, new in
                    if let new { withAnimation(DS.Motion.view) { proxy.scrollTo(new, anchor: .center) } }
                }
            }
        } else {
            VStack(spacing: 10) {
                Image(systemName: "quote.bubble").font(.system(size: 34, weight: .ultraLight))
                Text("No synced lyrics").font(DS.Font.headline)
                Text("Place a .lrc file next to the track with the same name.").font(DS.Font.callout)
            }
            .foregroundStyle(.white.opacity(0.35)).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// Honest signal-path readout: what libmpv reports, not what we hope it is.
struct SignalPathCard: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        let t = model.currentItem?.track
        VStack(alignment: .leading, spacing: 6) {
            Text("SIGNAL PATH").font(.system(size: 10, weight: .bold)).tracking(1.2).foregroundStyle(.white.opacity(0.5))
            row("Source", t.map { "\($0.formatBadge) · \($0.channels > 0 ? MPVTrack.layoutName($0.channels) : "")" } ?? model.mediaTitle)
            row("Decoded", model.audioInfo.isEmpty ? "—" : model.audioInfo)
            row("Output", deviceName)
            row("Mode", UserDefaults.standard.bool(forKey: "audioExclusive") ? "Exclusive" : "Shared (system mixer)")
        }
        .font(DS.Font.callout)
        .padding(DS.Space.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(cornerRadius: DS.Radius.lg)
    }

    private var deviceName: String {
        model.audioDevices.first { $0.id == model.outputDevice }?.name
            ?? (model.outputDevice.isEmpty ? "—" : model.outputDevice.replacingOccurrences(of: "coreaudio/", with: ""))
    }

    private func row(_ k: String, _ v: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(k).foregroundStyle(.white.opacity(0.55)).frame(width: 64, alignment: .leading)
            Text(v).foregroundStyle(.white).lineLimit(1)
        }
    }
}
