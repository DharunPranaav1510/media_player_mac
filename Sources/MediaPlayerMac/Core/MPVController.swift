import Foundation
import CMpv

enum MPVEvent {
    case property(String, MPVValue)
    case startFile
    case fileLoaded
    case endFile(reason: Int, error: Int32)
    case playbackRestart
    case shutdown
}

/// Owns the libmpv handle. All calls into libmpv are non-blocking (async commands, async property sets)
/// except the explicit `read…` helpers, which are for rarely-used settings queries.
final class MPVController {
    private(set) var handle: OpaquePointer!
    var renderContext: OpaquePointer?
    /// Makes the video view's GL context current (needed to free the render context safely).
    var glMakeCurrent: (() -> Void)?
    /// Delivered on the main queue.
    var onEvent: ((MPVEvent) -> Void)?
    var onRenderUpdate: (() -> Void)?

    private var eventThread: Thread?
    private let eventThreadExited = DispatchSemaphore(value: 0)
    private var running = false
    private var shutdownDone = false
    private var observed: [String: UInt64] = [:]

    init() {
        guard let h = mpv_create() else { fatalError("mpv_create failed. Is libmpv installed (brew install mpv)?") }
        handle = h
        // Video: we render via the render API into our own GL view; the OSD/UI is ours.
        set("vo", "libmpv")
        set("hwdec", "auto-safe")
        set("idle", "yes")
        set("keep-open", "yes")
        set("osc", "no")
        set("osd-level", "0")   // our UI shows its own toasts
        set("input-default-bindings", "no")
        set("input-vo-keyboard", "no")
        set("input-media-keys", "no")      // we own media keys through MPRemoteCommandCenter
        set("audio-display", "no")         // never show embedded cover art as a video track
        set("sub-auto", "fuzzy")
        set("volume-max", "200")
        set("gapless-audio", "weak")
        set("cache", "yes")
        set("demuxer-max-bytes", "150MiB")
        set("screenshot-format", "png")
        set("screenshot-template", "Screenshot %F %P")
        set("title", "")
        let d = UserDefaults.standard
        set("audio-exclusive", d.bool(forKey: "audioExclusive") ? "yes" : "no")
        set("coreaudio-change-physical-format", d.bool(forKey: "matchSampleRate") ? "yes" : "no")
        // MPM_MPV_LOG=1 streams verbose mpv logs to stderr for debugging.
        let verbose = ProcessInfo.processInfo.environment["MPM_MPV_LOG"] != nil
        set("terminal", verbose ? "yes" : "no")
        set("msg-level", verbose ? "all=v" : "all=warn")
        guard mpv_initialize(h) >= 0 else { fatalError("mpv_initialize failed") }
    }

    deinit { shutdown() }

    // MARK: Options / properties

    func set(_ name: String, _ value: String) {
        mpv_set_option_string(handle, name, value)
    }

    /// Async property set; safe from the main thread.
    func setProperty(_ name: String, _ value: String) {
        guard !shutdownDone else { return }
        var c = strdup(value)
        mpv_set_property_async(handle, 0, name, MPV_FORMAT_STRING, &c)
        free(c)
    }

    func setProperty(_ name: String, _ value: Double) {
        guard !shutdownDone else { return }
        var v = value
        mpv_set_property_async(handle, 0, name, MPV_FORMAT_DOUBLE, &v)
    }

    func setProperty(_ name: String, _ flag: Bool) {
        guard !shutdownDone else { return }
        var v: Int32 = flag ? 1 : 0
        mpv_set_property_async(handle, 0, name, MPV_FORMAT_FLAG, &v)
    }

    func command(_ args: [String]) {
        guard !shutdownDone else { return }
        var cargs: [UnsafePointer<CChar>?] = args.map { UnsafePointer(strdup($0)) } + [nil]
        mpv_command_async(handle, 0, &cargs)
        for p in cargs { free(UnsafeMutablePointer(mutating: p)) }
    }

    /// Blocking read; use only for infrequent queries (settings screens).
    func readNode(_ name: String) -> MPVValue {
        var node = mpv_node()
        guard mpv_get_property(handle, name, MPV_FORMAT_NODE, &node) >= 0 else { return .none }
        defer { mpv_free_node_contents(&node) }
        return withUnsafePointer(to: &node) { MPVValue.decode(node: $0) }
    }

    func readString(_ name: String) -> String? {
        guard let c = mpv_get_property_string(handle, name) else { return nil }
        defer { mpv_free(c) }
        return String(cString: c)
    }

    func observe(_ name: String, _ format: mpv_format) {
        let id = UInt64(observed.count + 1)
        observed[name] = id
        mpv_observe_property(handle, id, name, format)
    }

    // MARK: Event loop

    func startEventLoop() {
        guard !running else { return }
        running = true
        let t = Thread { [weak self] in self?.eventLoop() }
        t.name = "mpv.events"
        t.qualityOfService = .userInitiated
        eventThread = t
        t.start()
    }

    private func eventLoop() {
        // Capture the handle once: shutdown() joins this thread before destroying it.
        guard let h = handle else { eventThreadExited.signal(); return }
        defer { eventThreadExited.signal() }
        while running {
            guard let ev = mpv_wait_event(h, 0.25) else { continue }
            let id = ev.pointee.event_id
            if id == MPV_EVENT_NONE { continue }
            if let decoded = decode(ev) {
                DispatchQueue.main.async { [weak self] in self?.onEvent?(decoded) }
            }
            if id == MPV_EVENT_SHUTDOWN { break }
        }
    }

    private func decode(_ ev: UnsafeMutablePointer<mpv_event>) -> MPVEvent? {
        switch ev.pointee.event_id {
        case MPV_EVENT_START_FILE: return .startFile
        case MPV_EVENT_FILE_LOADED: return .fileLoaded
        case MPV_EVENT_PLAYBACK_RESTART: return .playbackRestart
        case MPV_EVENT_SHUTDOWN: return .shutdown
        case MPV_EVENT_END_FILE:
            guard let d = ev.pointee.data?.assumingMemoryBound(to: mpv_event_end_file.self) else { return nil }
            return .endFile(reason: Int(d.pointee.reason.rawValue), error: d.pointee.error)
        case MPV_EVENT_PROPERTY_CHANGE:
            guard let d = ev.pointee.data?.assumingMemoryBound(to: mpv_event_property.self) else { return nil }
            let prop = d.pointee
            let name = String(cString: prop.name)
            guard let data = prop.data else { return .property(name, .none) }
            switch prop.format {
            case MPV_FORMAT_FLAG: return .property(name, .flag(data.assumingMemoryBound(to: Int32.self).pointee != 0))
            case MPV_FORMAT_INT64: return .property(name, .int(data.assumingMemoryBound(to: Int64.self).pointee))
            case MPV_FORMAT_DOUBLE: return .property(name, .double(data.assumingMemoryBound(to: Double.self).pointee))
            case MPV_FORMAT_STRING:
                let p = data.assumingMemoryBound(to: UnsafePointer<CChar>?.self).pointee
                return .property(name, p.map { .string(String(cString: $0)) } ?? .none)
            case MPV_FORMAT_NODE:
                return .property(name, MPVValue.decode(node: UnsafePointer(data.assumingMemoryBound(to: mpv_node.self))))
            default: return .property(name, .none)
            }
        default: return nil
        }
    }

    // MARK: Render API

    /// Called from the GL view once its context is current.
    func createRenderContext(getProcAddress: @escaping @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>?) -> UnsafeMutableRawPointer?) {
        guard renderContext == nil else { return }
        var initParams = mpv_opengl_init_params(get_proc_address: getProcAddress, get_proc_address_ctx: nil)
        let apiType = strdup("opengl")
        defer { free(apiType) }
        var ctx: OpaquePointer?
        let rc = withUnsafeMutablePointer(to: &initParams) { initPtr -> Int32 in
            var params = [
                mpv_render_param(type: MPV_RENDER_PARAM_API_TYPE, data: UnsafeMutableRawPointer(apiType)),
                mpv_render_param(type: MPV_RENDER_PARAM_OPENGL_INIT_PARAMS, data: UnsafeMutableRawPointer(initPtr)),
                mpv_render_param(type: MPV_RENDER_PARAM_INVALID, data: nil),
            ]
            return mpv_render_context_create(&ctx, handle, &params)
        }
        guard rc >= 0, let ctx else {
            NSLog("mpv_render_context_create failed: \(rc)")
            return
        }
        renderContext = ctx
        mpv_render_context_set_update_callback(ctx, { opaque in
            guard let opaque else { return }
            let me = Unmanaged<MPVController>.fromOpaque(opaque).takeUnretainedValue()
            DispatchQueue.main.async { me.onRenderUpdate?() }
        }, Unmanaged.passUnretained(self).toOpaque())
    }

    func render(width: Int32, height: Int32) {
        guard let ctx = renderContext else { return }
        // libmpv only hands over new frames after the update callback is acknowledged with this call;
        // skipping it leaves the video stalled on a blank surface while audio keeps playing.
        _ = mpv_render_context_update(ctx)
        var fbo = mpv_opengl_fbo(fbo: 0, w: width, h: height, internal_format: 0)
        var flip: Int32 = 1
        withUnsafeMutablePointer(to: &fbo) { fboPtr in
            withUnsafeMutablePointer(to: &flip) { flipPtr in
                var params = [
                    mpv_render_param(type: MPV_RENDER_PARAM_OPENGL_FBO, data: UnsafeMutableRawPointer(fboPtr)),
                    mpv_render_param(type: MPV_RENDER_PARAM_FLIP_Y, data: UnsafeMutableRawPointer(flipPtr)),
                    mpv_render_param(type: MPV_RENDER_PARAM_INVALID, data: nil),
                ]
                _ = mpv_render_context_render(ctx, &params)
            }
        }
    }

    func reportSwap() {
        if let ctx = renderContext { mpv_render_context_report_swap(ctx) }
    }

    // MARK: Teardown (order matters: render context → handle)

    func shutdown() {
        guard !shutdownDone else { return }
        shutdownDone = true
        running = false
        // 1. Stop and join the event thread: destroying the handle while it sits in mpv_wait_event crashes.
        if let h = handle, eventThread != nil {
            mpv_wakeup(h)
            _ = eventThreadExited.wait(timeout: .now() + 2)
        }
        // 2. Free the render context with the GL context current.
        if let ctx = renderContext {
            mpv_render_context_set_update_callback(ctx, nil, nil)
            glMakeCurrent?()
            mpv_render_context_free(ctx)
            renderContext = nil
        }
        // 3. Destroy the core.
        if let h = handle {
            handle = nil
            mpv_terminate_destroy(h)
        }
    }
}
