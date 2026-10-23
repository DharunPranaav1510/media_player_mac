import SwiftUI
import AppKit
import OpenGL.GL3
import CMpv

/// OpenGL entry points for mpv. The two fence functions are deliberately withheld: in mpv 0.40/0.41 the
/// render API leaks one GL fence per frame (fixed upstream by f74adc4, not yet in a release).
/// Without sync objects mpv simply skips fencing. See docs/DECISIONS.md.
private func mpvGetProcAddress(_ ctx: UnsafeMutableRawPointer?, _ name: UnsafePointer<CChar>?) -> UnsafeMutableRawPointer? {
    guard let name else { return nil }
    let symbol = String(cString: name)
    if symbol == "glFenceSync" || symbol == "glFenceSyncAPPLE" { return nil }
    guard let bundle = CFBundleGetBundleWithIdentifier("com.apple.opengl" as CFString) else { return nil }
    return CFBundleGetFunctionPointerForName(bundle, symbol as CFString)
}

final class MPVGLView: NSOpenGLView {
    var mpv: MPVController?

    init(mpv: MPVController) {
        let attrs: [NSOpenGLPixelFormatAttribute] = [
            UInt32(NSOpenGLPFAOpenGLProfile), UInt32(NSOpenGLProfileVersion3_2Core),
            UInt32(NSOpenGLPFADoubleBuffer),
            UInt32(NSOpenGLPFAAccelerated),
            UInt32(NSOpenGLPFAColorSize), 24,
            UInt32(NSOpenGLPFAAllowOfflineRenderers),
            0,
        ]
        let format = NSOpenGLPixelFormat(attributes: attrs)
        super.init(frame: .zero, pixelFormat: format)!
        self.mpv = mpv
        wantsBestResolutionOpenGLSurface = true
        mpv.glMakeCurrent = { [weak self] in self?.openGLContext?.makeCurrentContext() }
        mpv.onRenderUpdate = { [weak self] in self?.needsDisplay = true }
    }

    required init?(coder: NSCoder) { fatalError() }

    override func prepareOpenGL() {
        super.prepareOpenGL()
        var interval: GLint = 1
        openGLContext?.setValues(&interval, for: .swapInterval)
        openGLContext?.makeCurrentContext()
        mpv?.createRenderContext(getProcAddress: mpvGetProcAddress)
    }

    override var isOpaque: Bool { true }
    override var acceptsFirstResponder: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = openGLContext else { return }
        ctx.makeCurrentContext()
        let size = convertToBacking(bounds).size
        if mpv?.renderContext != nil {
            mpv?.render(width: Int32(size.width), height: Int32(size.height))
        } else {
            glClearColor(0, 0, 0, 1)
            glClear(GLbitfield(GL_COLOR_BUFFER_BIT))
        }
        ctx.flushBuffer()
        mpv?.reportSwap()
    }

    override func reshape() {
        super.reshape()
        needsDisplay = true
    }
}

struct MPVVideoSurface: NSViewRepresentable {
    let mpv: MPVController
    func makeNSView(context: Context) -> MPVGLView { MPVGLView(mpv: mpv) }
    func updateNSView(_ nsView: MPVGLView, context: Context) {}
}
