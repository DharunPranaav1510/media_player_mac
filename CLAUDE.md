# CLAUDE.md

Mac-only music + video player. SwiftUI/AppKit UI, libmpv engine. See docs/DECISIONS.md.

## Build / test
- `make deps` (brew install mpv pkg-config), `make build`, `make test`, `make run`.
- `PlayerKit` is pure Foundation and unit-tested; keep logic there when it does not need mpv or AppKit.
- This repo is also developed from a Linux sandbox that cannot compile macOS code: rely on the GitHub Actions run
  (macos-15) for build/test feedback.

## Rules
- Only `Core/MPVController.swift` and `Core/MPVGLView.swift` import CMpv (plus `AppModel` for format constants).
- Never call blocking mpv APIs from the main thread; use `command` / `setProperty` (async). `readNode`/`readString`
  are for rare settings reads only.
- Observe mpv properties; never poll time-pos with a timer. Position/duration go to `PlaybackClock`.
- Shutdown order: free render context (with GL context current) → `mpv_terminate_destroy`.
- UI: tokens from `DS`, glass via `glassSurface`, every control has a label/help text, large lists must stay lazy.
- GPL-3.0: any new dependency must be GPL-compatible.
