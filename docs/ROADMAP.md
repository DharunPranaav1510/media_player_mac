# Roadmap

Done (v0.1): see README "What works today".

## Next (highest value first)
0. **CinemaLink** (local Wi‑Fi remote): Phase 1 lands an in-process LAN HTTP/WebSocket control server with pairing
   tokens and a minimal web remote (play/pause/seek). Later phases: full media controls, PWA UI + QR pairing, optional native app.
1. **Bit-perfect music engine**: CoreAudio HAL IOProc, hog + integer mode, per-track sample-rate switching, pre-decoded
   next track, null-test harness. mpv cannot do gapless and per-track rate switching together.
2. **Vulkan/gpu-next video backend** (MoltenVK in a CAMetalLayer) behind a feature flag; HDR EDR tuning; Dolby Vision P5.
3. Seek-bar hover thumbnails (second headless mpv in a helper process).
4. CUE sheets, ReplayGain scanning (EBU R128), tag editing, MusicBrainz art/metadata.
5. SQLite (GRDB) library, FSEvents watching, 100k-track performance (AppKit collection views).
6. Online subtitle search, DVD/Blu-ray titles, streaming URLs/yt-dlp, podcasts/radio.
7. Mini player, menu-bar player, widgets, AppleScript, Shortcuts.
8. Developer ID signing, notarisation, Sparkle updates, Homebrew cask.
9. Convert/Save and streaming output (FFmpeg helper) for VLC parity; casting.

## VLC parity gaps (not yet implemented)
Convert/Stream, bookmarks, video effects beyond picture adjust (sharpen, grain, 3D), audio compressor/normaliser UI,
spatialiser, remote HTTP interface, podcast directory, UPnP browsing, Lua extensions.
