import SwiftUI
import PlayerKit
import UniformTypeIdentifiers

struct RootView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ZStack {
            // The video surface stays alive for the whole session (mpv's render context is tied to it).
            MPVVideoSurface(mpv: model.mpv).ignoresSafeArea()

            if model.isVideoMode {
                VideoPlayerView().transition(.opacity)
            } else {
                LibraryShell()
                    .background(DS.Color.bgBase.ignoresSafeArea())
                    .transition(.opacity)
            }

            if model.showHero && !model.isVideoMode {
                NowPlayingHero()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(2)
            }

            ToastView().zIndex(5)
        }
        .animation(DS.Motion.view, value: model.isVideoMode)
        .animation(DS.Motion.hero, value: model.showHero)
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            Task {
                var urls: [URL] = []
                for p in providers {
                    if let item = try? await p.loadItem(forTypeIdentifier: UTType.fileURL.identifier),
                       let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) { urls.append(url) }
                }
                await MainActor.run { model.open(urls: urls) }
            }
            return true
        }
        .alert("Playback problem", isPresented: Binding(get: { model.errorMessage != nil },
                                                        set: { if !$0 { model.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(model.errorMessage ?? "") }
    }
}

struct ToastView: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        VStack {
            if let t = model.toast {
                Text(t)
                    .font(DS.Font.headline)
                    .foregroundStyle(DS.Color.textPrimary)
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .glassSurface(cornerRadius: 22)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                    .padding(.top, 48)
            }
            Spacer()
        }
        .allowsHitTesting(false)
    }
}

struct LibraryShell: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var library: LibraryStore

    var body: some View {
        NavigationSplitView {
            Sidebar()
                .navigationSplitViewColumnWidth(min: 180, ideal: 220, max: 300)
        } detail: {
            NavigationStack {
                Group {
                    switch model.section {
                    case .home: HomeView()
                    case .albums: AlbumsView()
                    case .songs: SongsView()
                    case .movies: VideosView()
                    }
                }
                .navigationDestination(for: AlbumGroup.ID.self) { id in
                    if let album = library.album(id: id) { AlbumDetailView(album: album) }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if model.currentItem != nil { NowPlayingBar().padding(.horizontal, DS.Space.lg).padding(.bottom, DS.Space.md) }
            }
        }
        .searchable(text: $model.searchText, placement: .toolbar, prompt: "Search")
        .inspector(isPresented: $model.showQueue) {
            QueueView().inspectorColumnWidth(min: 260, ideal: 320, max: 420)
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { model.showQueue.toggle() } label: { Label("Queue", systemImage: "list.bullet") }
                    .help("Show queue")
            }
        }
    }
}

struct Sidebar: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var library: LibraryStore

    var body: some View {
        List(selection: Binding(get: { model.section }, set: { if let s = $0 { model.section = s } })) {
            Section("Library") {
                ForEach(SidebarSection.allCases) { s in
                    Label(s.rawValue, systemImage: s.symbol).tag(s)
                }
            }
            Section("Sources") {
                ForEach(library.roots, id: \.self) { root in
                    Label((root as NSString).lastPathComponent, systemImage: "folder")
                        .help(root)
                        .contextMenu {
                            Button("Remove from Library") { library.removeRoot(root) }
                            Button("Show in Finder") { NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: root) }
                        }
                }
                Button { OpenPanels.addLibraryFolder(model) } label: {
                    Label("Add Folder…", systemImage: "plus.circle")
                }
                .buttonStyle(.plain).foregroundStyle(DS.Color.textSecondary)
            }
            if library.isScanning {
                Section {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("Scanning… \(library.scanProgress)").font(DS.Font.caption).foregroundStyle(DS.Color.textSecondary)
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .top) { Color.clear.frame(height: 6) }
    }
}
