# Architecture decisions

## ADR-001: libmpv for video and for v1 audio
mpv/FFmpeg gives VLC-class format coverage, libass subtitles, hardware decoding and tuned A/V sync. Writing a decoder
engine is out of scope. All mpv access goes through `MPVController`.

## ADR-002: Native SwiftUI/AppKit, not Qt
Mac-only product; Liquid Glass, vibrancy, full-screen/Spaces and accessibility come free with native controls.

## ADR-003: OpenGL render API first, Vulkan/gpu-next later
Upstream libmpv's render API only supports OpenGL/software; gpu-next (best HDR/Dolby Vision) is reachable only via
`wid` embedding with MoltenVK, which needs a spike on real hardware. v1 ships the proven OpenGL path via an
`NSOpenGLView`. The `MPVVideoSurface` view is the seam where a second backend plugs in.

**GL fence leak:** mpv 0.40/0.41's render API leaks one GL fence per frame (fixed upstream by f74adc4, unreleased).
Withholding `glFenceSync` was tried and breaks mpv 0.41: it requires the function for GL 3.2 and fails render-context creation (blank video), so it is provided and the leak accepted until mpv ≥ 0.42.

## ADR-004: Library stored as JSON, not SQLite (yet)
Fine to tens of thousands of tracks. Move to GRDB/SQLite (schema in the research report) before targeting 100k.

## ADR-005: Distribution
Direct (Developer ID + notarisation + Sparkle), not the Mac App Store: GPL licensing and the sandbox conflict with
sibling-file access, helper processes and exclusive audio.

## ADR-006: CinemaLink control plane in-process (Swift + Network.framework)
Phase 1 embeds the LAN HTTP/WebSocket server in the Mac app so commands call `AppModel` directly (no sidecar IPC).
Protocol is JSON over HTTP/WS so a future Node/Python process or React PWA can speak the same language. Pairing is a
local token (QR UI later). Bind to the LAN only; never stream video off the Mac.

## UI rules
- Design tokens live in `UI/DesignTokens.swift`; no literal colours/sizes in views.
- Liquid Glass (`glassSurface`) only on floating controls, never behind dense text.
- 1 Hz+ updating state (position) lives in `PlaybackClock`, observed only by leaf views.
