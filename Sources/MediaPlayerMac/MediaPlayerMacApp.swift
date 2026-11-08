import SwiftUI
import AppKit
import PlayerKit

@main
struct MediaPlayerMacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var model = AppModel.shared

    var body: some Scene {
        Window("Media Player", id: "main") {
            RootView()
                .environmentObject(model)
                .environmentObject(model.library)
                .frame(minWidth: 960, minHeight: 600)
                .preferredColorScheme(.dark)
                .background(WindowConfigurator())
        }
        .defaultSize(width: 1280, height: 800)
        .commands { AppCommands(model: model) }

        Settings {
            SettingsView()
                .environmentObject(model)
                .environmentObject(model.library)
                .preferredColorScheme(.dark)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        if ProcessInfo.processInfo.environment["MPM_CINEMALINK_SMOKE"] != nil {
            runCinemaLinkSmoke()
            return
        }
        if let path = ProcessInfo.processInfo.environment["MPM_SELFTEST"] { runSelfTest(path: path) }
    }

    /// CI hook: `MPM_CINEMALINK_SMOKE=1` starts the LAN control server, pairs over HTTP, issues play via
    /// `/api/command`, and exits (0 = pass). Does not require a media file.
    private func runCinemaLinkSmoke() {
        // Ensure AppModel (and CinemaLink attach) exists before starting the server.
        _ = AppModel.shared
        // Use a high port so smoke tests do not clash with a running player.
        CinemaLinkAuth.port = 18787
        let token = CinemaLinkAuth.regenerateToken()
        CinemaLinkController.shared.start()
        // Work off the main thread so URLSession + main-queue command handlers can run.
        DispatchQueue.global(qos: .userInitiated).async {
            Thread.sleep(forTimeInterval: 0.5)
            var ok = false
            var detail = ""
            defer {
                print("CINEMALINK_SMOKE \(ok ? "OK" : "FAIL") \(detail)")
                fflush(stdout)
                DispatchQueue.main.sync {
                    CinemaLinkController.shared.stop(disable: true)
                    AppModel.shared.shutdown()
                }
                exit(ok ? 0 : 1)
            }
            let running = DispatchQueue.main.sync { CinemaLinkController.shared.isRunning }
            let err = DispatchQueue.main.sync { CinemaLinkController.shared.lastError }
            guard running else {
                detail = "server_not_running error=\(err ?? "none")"
                return
            }
            let base = "http://127.0.0.1:18787"
            guard let healthURL = URL(string: "\(base)/api/health"),
                  let healthData = try? Data(contentsOf: healthURL),
                  let health = String(data: healthData, encoding: .utf8),
                  health.contains("cinemalink") else {
                detail = "health_failed"
                return
            }
            var pairReq = URLRequest(url: URL(string: "\(base)/api/pair")!)
            pairReq.httpMethod = "POST"
            pairReq.setValue("application/json", forHTTPHeaderField: "Content-Type")
            pairReq.httpBody = Data(#"{"token":"\#(token)"}"#.utf8)
            let pairSem = DispatchSemaphore(value: 0)
            var pairOK = false
            URLSession.shared.dataTask(with: pairReq) { data, resp, _ in
                let code = (resp as? HTTPURLResponse)?.statusCode ?? -1
                let body = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
                pairOK = code == 200 && body.contains("accessToken")
                pairSem.signal()
            }.resume()
            _ = pairSem.wait(timeout: .now() + 3)
            guard pairOK else {
                detail = "pair_failed"
                return
            }
            var cmdReq = URLRequest(url: URL(string: "\(base)/api/command?token=\(token)")!)
            cmdReq.httpMethod = "POST"
            cmdReq.setValue("application/json", forHTTPHeaderField: "Content-Type")
            cmdReq.httpBody = Data(#"{"op":"play"}"#.utf8)
            let cmdSem = DispatchSemaphore(value: 0)
            var cmdOK = false
            URLSession.shared.dataTask(with: cmdReq) { _, resp, _ in
                cmdOK = (resp as? HTTPURLResponse)?.statusCode == 200
                cmdSem.signal()
            }.resume()
            _ = cmdSem.wait(timeout: .now() + 3)
            Thread.sleep(forTimeInterval: 0.3)
            let applied = DispatchQueue.main.sync { CinemaLinkController.shared.lastAppliedOp }
            guard cmdOK else {
                detail = "command_http_failed"
                return
            }
            guard applied == .play else {
                detail = "command_not_applied last=\(String(describing: applied))"
                return
            }
            ok = true
            detail = "port=18787 health=ok pair=ok command=play"
        }
    }

    /// CI hook: `MPM_SELFTEST=/path/to/media` plays the file through the real engine, checks that playback
    /// advances and tracks are discovered, prints a verdict and exits (0 = pass).
    private func runSelfTest(path: String) {
        let model = AppModel.shared
        model.open(urls: [URL(fileURLWithPath: path)])
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
            let pos = model.clock.position
            let ok = pos > 0.5 && !model.isIdle && !model.tracks.isEmpty
            print("SELFTEST \(ok ? "OK" : "FAIL") file=\((path as NSString).lastPathComponent) position=\(String(format: "%.2f", pos)) "
                  + "duration=\(String(format: "%.2f", model.clock.duration)) tracks=\(model.tracks.count) "
                  + "video=\(model.hasVideo) renderContext=\(model.mpv.renderContext != nil) audioInfo=\"\(model.audioInfo)\" videoInfo=\"\(model.videoInfo)\" "
                  + "error=\(model.errorMessage ?? "none")")
            fflush(stdout)
            model.shutdown()
            exit(ok ? 0 : 1)
        }
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationWillTerminate(_ notification: Notification) { AppModel.shared.shutdown() }
    func application(_ application: NSApplication, open urls: [URL]) { AppModel.shared.open(urls: urls) }
}

/// Transparent full-size title bar so video and artwork run edge to edge.
struct WindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let v = NSView()
        DispatchQueue.main.async {
            guard let w = v.window else { return }
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.styleMask.insert(.fullSizeContentView)
            w.isMovableByWindowBackground = false
            w.backgroundColor = NSColor(red: 0.055, green: 0.059, blue: 0.071, alpha: 1)
        }
        return v
    }
    func updateNSView(_ nsView: NSView, context: Context) {}
}

struct AppCommands: Commands {
    let model: AppModel

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Open…") { OpenPanels.openFiles(model) }.keyboardShortcut("o")
            Button("Open Folder…") { OpenPanels.openFolder(model) }.keyboardShortcut("o", modifiers: [.command, .shift])
            Button("Add Folder to Library…") { OpenPanels.addLibraryFolder(model) }.keyboardShortcut("l", modifiers: [.command, .shift])
        }
        CommandMenu("Playback") {
            Button("Play / Pause") { model.togglePause() }
            Button("Next") { model.next() }.keyboardShortcut(.rightArrow, modifiers: .command)
            Button("Previous") { model.previous() }.keyboardShortcut(.leftArrow, modifiers: .command)
            Divider()
            Button("Skip Forward 5s") { model.seek(by: 5) }
            Button("Skip Back 5s") { model.seek(by: -5) }
            Button("Skip Forward 30s") { model.seek(by: 30) }
            Button("Skip Back 30s") { model.seek(by: -30) }
            Divider()
            Button("Faster") { model.setSpeed(min(4, model.speed + 0.25)) }
            Button("Slower") { model.setSpeed(max(0.25, model.speed - 0.25)) }
            Button("Normal Speed") { model.setSpeed(1) }
            Divider()
            Button("Step Frame Forward") { model.frameStep(back: false) }
            Button("Step Frame Back") { model.frameStep(back: true) }
            Button("A–B Loop") { model.cycleABLoop() }
            Button("Toggle Loop") { model.toggleLoopFile() }
            Divider()
            Button("Stop") { model.stop() }.keyboardShortcut(".", modifiers: .command)
        }
        CommandMenu("Video") {
            Button("Toggle Full Screen") { model.toggleFullscreen() }
            Button("Always on Top") { model.toggleAlwaysOnTop() }
            Button("Take Screenshot") { model.screenshot() }
            Button("Statistics") { model.toggleStats() }
            Divider()
            Button("Add Subtitle File…") { model.addSubtitleFile() }
            Button("Cycle Subtitle Track") { model.cycleSubtitle() }
            Button("Cycle Audio Track") { model.cycleAudio() }
        }
    }
}

enum OpenPanels {
    static func openFiles(_ model: AppModel) {
        let p = NSOpenPanel()
        p.allowsMultipleSelection = true
        p.canChooseDirectories = true
        p.message = "Choose audio or video files"
        if p.runModal() == .OK { model.open(urls: p.urls) }
    }
    static func openFolder(_ model: AppModel) {
        let p = NSOpenPanel()
        p.canChooseFiles = false
        p.canChooseDirectories = true
        if p.runModal() == .OK { model.open(urls: p.urls) }
    }
    static func addLibraryFolder(_ model: AppModel) {
        let p = NSOpenPanel()
        p.canChooseFiles = false
        p.canChooseDirectories = true
        p.allowsMultipleSelection = true
        p.message = "Choose folders containing music or videos"
        if p.runModal() == .OK { p.urls.forEach { model.library.addRoot($0) } }
    }
}
