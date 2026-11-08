# Media Player for Mac

A native macOS music and video player: **libmpv** for playback (MKV, FLAC and everything FFmpeg understands),
**SwiftUI/AppKit** for the interface, Liquid Glass on macOS 26+.

## Run it (on your Mac)

Prerequisites: Xcode (or Command Line Tools) and [Homebrew](https://brew.sh).

```bash
git clone https://github.com/DharunPranaav1510/media_player_mac.git
cd media_player_mac
git checkout claude/media-player-mac-setup-f9mlsr   # or `git pull` if you already cloned
make deps      # brew install mpv pkg-config
make run       # builds a release .app and opens it
```

No toolchain handy? Every push builds a **self-contained .app** in GitHub Actions (Actions tab → latest run → artifact
`MediaPlayer-macos-arm64`, Apple silicon, macOS 14+). CI launches it, plays a generated FLAC and MKV through the real
engine, and fails the run if either does not play. It is not notarised yet, so after unzipping:

```bash
xattr -cr MediaPlayer.app && open MediaPlayer.app
```

Other targets: `make test` (unit tests), `make standalone` (bundles libmpv; needs `brew install dylibbundler`).

## What works today

- Plays audio and video from anywhere: open files/folders, drag and drop, Finder "Open With", Dock drop.
- **Music library**: add folders, background scan (own FLAC tag parser; AVFoundation for the rest), album grid with
  cover art, album pages, searchable songs table, hi-res badges, queue, Play Next / Add to Queue, gapless albums.
- **Now Playing hero**: artwork-tinted ambient background, synced lyrics (`.lrc` next to the file), signal-path card.
- **Video player**: edge-to-edge, glass OSD that auto-hides, scrubber with chapter ticks, audio/subtitle track pickers
  (incl. external subtitles, delay, size), chapters, speed, frame step, A-B loop, picture adjustments, aspect/rotate,
  screenshots, resume where you left off, always-on-top, stats overlay.
- 10-band equalizer (music and video), ReplayGain, audio device picker, exclusive mode toggle, gapless modes.
- Media keys, Control Center / AirPods controls (Now Playing integration).
- **CinemaLink (Phase 1)**: local Wi‑Fi remote — enable in Settings → CinemaLink, open the LAN URL on iPhone/iPad,
  pair with the token, then play/pause/seek while video stays on the Mac. See [docs/CINEMALINK.md](docs/CINEMALINK.md).
- Keys: `Space` play/pause, `←/→` seek (⇧ = 30 s), `↑/↓` volume, `F` full screen, `M` mute, `S` screenshot,
  `C`/`A` cycle subtitle/audio, `[ ] \` speed, `, .` frame step, `Z/X` subtitle delay, `N/P` next/previous, `I` stats.

## What has and hasn't been verified

Verified by CI on a macOS 15 arm64 runner: the project builds, 12 unit tests pass (FLAC tags, LRC, grouping, formatting),
the standalone app launches and stays up, and a FLAC and an MKV play through libmpv with advancing position.
**Not verified:** how the UI looks and feels, HDR, hardware decoding, real audio devices, and large libraries. Those need a real Mac.
One open question from CI: the video info chip (resolution / HDR) stayed empty for the test MKV, so it may not populate; the
video itself reached a render context, but whether frames actually draw on screen has only ever been exercised headless.

## Known limits (see docs/ROADMAP.md)

- Audio goes through mpv's CoreAudio output. "Exclusive" and "match sample rate" are mpv's implementation;
  the dedicated bit-perfect/gapless engine from the research plan is not built yet, and the signal-path card says so honestly.
- Video uses mpv's OpenGL render API (HDR tone-mapped, but not the Vulkan/gpu-next path; Dolby Vision profile 5 may look off).
- No seek-bar thumbnails, CUE sheets, online subtitles, casting, or disc menus yet.
- Not notarised; the standalone build is ad-hoc signed.

Docs: [docs/DECISIONS.md](docs/DECISIONS.md) · [docs/ROADMAP.md](docs/ROADMAP.md) · [CLAUDE.md](CLAUDE.md)

Licence: GPL-3.0-or-later (links GPL builds of mpv/FFmpeg).
