import SwiftUI
import PlayerKit

// MARK: Home

struct HomeView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var library: LibraryStore

    private var resumeVideos: [(VideoItem, Double)] {
        let all = ResumeStore.all
        return library.videos.compactMap { v in all[v.path].map { (v, $0) } }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Space.xxl) {
                Text(greeting).font(DS.Font.display).foregroundStyle(DS.Color.textPrimary)

                if library.roots.isEmpty && library.tracks.isEmpty {
                    EmptyHome()
                } else {
                    if !resumeVideos.isEmpty {
                        Shelf(title: "Continue Watching") {
                            ForEach(resumeVideos, id: \.0.id) { v, pos in
                                VideoCard(video: v, progress: pos).onTapGesture { model.play(video: v) }
                            }
                        }
                    }
                    let recent = Array(library.albums.sorted { $0.newestMTime > $1.newestMTime }.prefix(14))
                    if !recent.isEmpty {
                        Shelf(title: "Recently Added") {
                            ForEach(recent) { a in AlbumCard(album: a).frame(width: 176) }
                        }
                    }
                    if !library.videos.isEmpty {
                        Shelf(title: "Videos") {
                            ForEach(library.videos.prefix(14)) { v in
                                VideoCard(video: v, progress: nil).onTapGesture { model.play(video: v) }
                            }
                        }
                    }
                }
            }
            .padding(DS.Space.xl)
            .padding(.top, 20)
        }
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        return h < 5 ? "Late night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"
    }
}

struct EmptyHome: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        VStack(spacing: DS.Space.lg) {
            Image(systemName: "waveform.circle").font(.system(size: 64, weight: .ultraLight)).foregroundStyle(DS.Color.signalHiRes)
            Text("Bring in your music and movies").font(DS.Font.title1)
            Text("Add a folder to build your library, or drop any audio or video file anywhere in this window.\nFLAC, MKV and everything else VLC plays.")
                .multilineTextAlignment(.center).foregroundStyle(DS.Color.textSecondary)
            HStack(spacing: DS.Space.md) {
                Button { OpenPanels.addLibraryFolder(model) } label: { Label("Add Folder to Library", systemImage: "folder.badge.plus") }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                Button { OpenPanels.openFiles(model) } label: { Label("Open File…", systemImage: "doc") }
                    .controlSize(.large)
            }
        }
        .frame(maxWidth: .infinity).padding(.vertical, 80)
    }
}

struct Shelf<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.md) {
            Text(title).font(DS.Font.title2).foregroundStyle(DS.Color.textPrimary)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: DS.Space.lg) { content }.padding(.bottom, 4)
            }
        }
    }
}

// MARK: Cards

struct AlbumCard: View {
    @EnvironmentObject var model: AppModel
    let album: AlbumGroup
    @State private var hovering = false

    var body: some View {
        NavigationLink(value: album.id) {
            VStack(alignment: .leading, spacing: 8) {
                ArtworkView(trackPath: album.tracks.first?.path, maxPixel: 440)
                    .overlay(alignment: .bottomTrailing) {
                        Button { model.play(album: album) } label: {
                            Image(systemName: "play.fill").font(.system(size: 14, weight: .bold))
                                .frame(width: 36, height: 36).glassSurface(cornerRadius: 18)
                        }
                        .buttonStyle(.plain).padding(8)
                        .opacity(hovering ? 1 : 0).scaleEffect(hovering ? 1 : 0.8)
                        .help("Play album")
                    }
                    .shadow(color: .black.opacity(hovering ? 0.5 : 0.25), radius: hovering ? 14 : 6, y: hovering ? 8 : 3)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(album.title).font(DS.Font.body.weight(.medium)).lineLimit(1)
                        if album.isHiRes { FormatBadge(text: "HI-RES", hiRes: true) }
                    }
                    Text([album.artist, album.year > 0 ? String(album.year) : nil].compactMap { $0 }.joined(separator: " · "))
                        .font(DS.Font.callout).foregroundStyle(DS.Color.textSecondary).lineLimit(1)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .scaleEffect(hovering ? 1.02 : 1)
        .animation(DS.Motion.hover, value: hovering)
        .onHover { hovering = $0 }
        .contextMenu {
            Button("Play") { model.play(album: album) }
            Button("Shuffle") { model.play(album: album, shuffle: true) }
            Button("Play Next") { model.enqueue(album.tracks.map(AppModel.item(for:)), next: true) }
            Button("Add to Queue") { model.enqueue(album.tracks.map(AppModel.item(for:)), next: false) }
        }
    }
}

struct VideoCard: View {
    let video: VideoItem
    let progress: Double?
    @State private var hovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .bottomLeading) {
                LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: "play.fill").font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(.white.opacity(hovering ? 0.95 : 0.55)).frame(maxWidth: .infinity, maxHeight: .infinity)
                HStack { FormatBadge(text: video.ext); Spacer() }.padding(8)
                if progress != nil {
                    Rectangle().fill(DS.Color.signalHiRes).frame(width: 80, height: 3)
                }
            }
            .frame(width: 240, height: 135)
            .clipShape(RoundedRectangle(cornerRadius: DS.Radius.md, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: DS.Radius.md, style: .continuous).strokeBorder(.white.opacity(0.08)))
            .shadow(color: .black.opacity(hovering ? 0.5 : 0.2), radius: hovering ? 12 : 4, y: 4)
            Text(video.title).font(DS.Font.body.weight(.medium)).lineLimit(1).frame(width: 240, alignment: .leading)
        }
        .scaleEffect(hovering ? 1.02 : 1)
        .animation(DS.Motion.hover, value: hovering)
        .onHover { hovering = $0 }
        .contentShape(Rectangle())
    }

    /// Stable, tasteful gradient per title (no poster scraping yet).
    private var gradient: [Color] {
        var h = 5381
        for u in video.title.unicodeScalars { h = (h &* 33) &+ Int(u.value) }
        let hue = Double(abs(h) % 360) / 360
        return [Color(hue: hue, saturation: 0.45, brightness: 0.42), Color(hue: (hue + 0.08).truncatingRemainder(dividingBy: 1), saturation: 0.55, brightness: 0.18)]
    }
}

// MARK: Albums

struct AlbumsView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var library: LibraryStore
    private let columns = [GridItem(.adaptive(minimum: 168, maximum: 230), spacing: DS.Space.xl, alignment: .top)]

    private var filtered: [AlbumGroup] {
        let q = model.searchText.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return library.albums }
        return library.albums.filter { $0.title.lowercased().contains(q) || $0.artist.lowercased().contains(q) }
    }

    var body: some View {
        ScrollView {
            if library.albums.isEmpty { EmptyHome() } else {
                VStack(alignment: .leading, spacing: DS.Space.lg) {
                    Text("Albums").font(DS.Font.display)
                    Text("\(filtered.count) albums").font(DS.Font.callout).foregroundStyle(DS.Color.textSecondary)
                    LazyVGrid(columns: columns, alignment: .leading, spacing: DS.Space.xl) {
                        ForEach(filtered) { AlbumCard(album: $0) }
                    }
                }
                .padding(DS.Space.xl).padding(.top, 20)
            }
        }
    }
}

struct AlbumDetailView: View {
    @EnvironmentObject var model: AppModel
    let album: AlbumGroup

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Space.xl) {
                HStack(alignment: .bottom, spacing: DS.Space.xl) {
                    ArtworkView(trackPath: album.tracks.first?.path, maxPixel: 700, cornerRadius: DS.Radius.md)
                        .frame(width: 240, height: 240)
                        .shadow(color: .black.opacity(0.5), radius: 20, y: 10)
                    VStack(alignment: .leading, spacing: 8) {
                        Text(album.title).font(DS.Font.display).lineLimit(2)
                        Text(album.artist).font(DS.Font.title2).foregroundStyle(DS.Color.textSecondary)
                        HStack(spacing: 8) {
                            if album.year > 0 { Text(String(album.year)) }
                            Text("\(album.tracks.count) tracks")
                            Text(TimeFormat.summary(album.duration))
                            FormatBadge(text: album.codecSummary, hiRes: album.isHiRes)
                        }
                        .font(DS.Font.callout).foregroundStyle(DS.Color.textTertiary)
                        HStack(spacing: DS.Space.md) {
                            Button { model.play(album: album) } label: { Label("Play", systemImage: "play.fill").frame(minWidth: 70) }
                                .buttonStyle(.borderedProminent).controlSize(.large)
                            Button { model.play(album: album, shuffle: true) } label: { Label("Shuffle", systemImage: "shuffle") }
                                .controlSize(.large)
                        }
                        .padding(.top, 6)
                    }
                    Spacer()
                }
                VStack(spacing: 0) {
                    ForEach(Array(album.tracks.enumerated()), id: \.element.id) { i, t in
                        TrackRow(track: t, index: i, showDisc: Set(album.tracks.map(\.discNumber)).count > 1) {
                            model.play(album: album, startAt: i)
                        }
                        Divider().overlay(DS.Color.separator)
                    }
                }
            }
            .padding(DS.Space.xl).padding(.top, 20)
        }
        .navigationBarBackButtonHidden(false)
    }
}

struct TrackRow: View {
    @EnvironmentObject var model: AppModel
    let track: TrackInfo
    let index: Int
    let showDisc: Bool
    let onPlay: () -> Void
    @State private var hovering = false

    private var isCurrent: Bool { model.currentItem?.url.path == track.path }

    var body: some View {
        HStack(spacing: DS.Space.md) {
            ZStack {
                if isCurrent {
                    Image(systemName: model.isPaused ? "pause.fill" : "speaker.wave.2.fill").foregroundStyle(DS.Color.signalHiRes)
                } else if hovering {
                    Image(systemName: "play.fill")
                } else {
                    Text(track.trackNumber > 0 ? (showDisc ? "\(track.discNumber)-\(track.trackNumber)" : "\(track.trackNumber)") : "\(index + 1)")
                        .foregroundStyle(DS.Color.textTertiary)
                }
            }
            .font(DS.Font.time).frame(width: 40)
            VStack(alignment: .leading, spacing: 1) {
                Text(track.title).font(DS.Font.body.weight(isCurrent ? .semibold : .regular))
                    .foregroundStyle(isCurrent ? DS.Color.signalHiRes : DS.Color.textPrimary).lineLimit(1)
                if !track.artist.isEmpty {
                    Text(track.artist).font(DS.Font.caption).foregroundStyle(DS.Color.textSecondary).lineLimit(1)
                }
            }
            Spacer()
            FormatBadge(text: track.formatBadge, hiRes: track.isHiRes)
            Text(TimeFormat.clock(track.duration)).font(DS.Font.time).foregroundStyle(DS.Color.textSecondary).frame(width: 52, alignment: .trailing)
        }
        .padding(.vertical, 8).padding(.horizontal, 10)
        .background(RoundedRectangle(cornerRadius: DS.Radius.sm).fill(Color.white.opacity(hovering ? 0.06 : 0)))
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .onTapGesture(count: 2, perform: onPlay)
        .contextMenu {
            Button("Play") { onPlay() }
            Button("Play Next") { model.enqueue([AppModel.item(for: track)], next: true) }
            Button("Add to Queue") { model.enqueue([AppModel.item(for: track)], next: false) }
            Divider()
            Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([track.url]) }
        }
    }
}

// MARK: Songs

struct SongsView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var library: LibraryStore
    @State private var selection = Set<TrackInfo.ID>()
    @State private var sortOrder = [KeyPathComparator(\TrackInfo.title)]

    private var rows: [TrackInfo] {
        let q = model.searchText.trimmingCharacters(in: .whitespaces).lowercased()
        let base = q.isEmpty ? library.tracks : library.tracks.filter {
            $0.title.lowercased().contains(q) || $0.artist.lowercased().contains(q) || $0.album.lowercased().contains(q)
        }
        return base.sorted(using: sortOrder)
    }

    var body: some View {
        Table(rows, selection: $selection, sortOrder: $sortOrder) {
            TableColumn("Title", value: \.title) { t in
                HStack(spacing: 10) {
                    ArtworkView(trackPath: t.path, maxPixel: 80, cornerRadius: 4).frame(width: 30, height: 30)
                    Text(t.title).lineLimit(1)
                }
            }
            TableColumn("Artist", value: \.artist) { Text($0.artist).foregroundStyle(DS.Color.textSecondary) }
            TableColumn("Album", value: \.album) { Text($0.album).foregroundStyle(DS.Color.textSecondary) }
            TableColumn("Format") { FormatBadge(text: $0.formatBadge, hiRes: $0.isHiRes) }.width(min: 90, ideal: 110)
            TableColumn("Time") { Text(TimeFormat.clock($0.duration)).font(DS.Font.time).foregroundStyle(DS.Color.textSecondary) }
                .width(60)
        }
        .contextMenu(forSelectionType: TrackInfo.ID.self) { ids in
            Button("Play") { play(ids) }
            Button("Add to Queue") { model.enqueue(rows.filter { ids.contains($0.id) }.map(AppModel.item(for:)), next: false) }
        } primaryAction: { ids in play(ids) }
        .safeAreaInset(edge: .top) { Color.clear.frame(height: 28) }
        .overlay { if library.tracks.isEmpty { EmptyHome() } }
    }

    private func play(_ ids: Set<TrackInfo.ID>) {
        guard let first = ids.first, let start = rows.firstIndex(where: { $0.id == first }) else { return }
        model.play(tracks: rows, startAt: start)
    }
}

// MARK: Videos

struct VideosView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var library: LibraryStore
    private let columns = [GridItem(.adaptive(minimum: 240, maximum: 300), spacing: DS.Space.xl, alignment: .top)]

    private var filtered: [VideoItem] {
        let q = model.searchText.trimmingCharacters(in: .whitespaces).lowercased()
        return q.isEmpty ? library.videos : library.videos.filter { $0.title.lowercased().contains(q) }
    }

    var body: some View {
        ScrollView {
            if library.videos.isEmpty { EmptyHome() } else {
                VStack(alignment: .leading, spacing: DS.Space.lg) {
                    Text("Videos").font(DS.Font.display)
                    LazyVGrid(columns: columns, alignment: .leading, spacing: DS.Space.xl) {
                        ForEach(filtered) { v in
                            VideoCard(video: v, progress: ResumeStore.position(for: v.path))
                                .onTapGesture { model.play(video: v) }
                                .contextMenu {
                                    Button("Play") { model.play(video: v) }
                                    Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([v.url]) }
                                }
                        }
                    }
                }
                .padding(DS.Space.xl).padding(.top, 20)
            }
        }
    }
}
