# CinemaLink (Phase 1)

Local-network remote control for this Mac player. Video stays on the Mac → HDMI path; the phone only sends commands and receives status.

## What Phase 1 includes

- In-process LAN HTTP + WebSocket server (Swift `Network.framework`), default port **8787**
- Pairing token (Settings → CinemaLink); required for `/api/*` and `/ws`
- Minimal web remote: play / pause / seek (±5 / ±10 / ±30) and timeline scrubber
- Commands call `AppModel` (`setPaused`, `togglePause`, `seek`, `seekBy`)

## How to try it on the Mac

```bash
make run
```

1. Open **Settings → CinemaLink**
2. Enable **CinemaLink remote**
3. Copy the pairing token and note the `http://<lan-ip>:8787/` URL
4. On iPhone/iPad (same Wi‑Fi), open that URL in Safari, paste the token, Connect
5. Play something on the Mac, then use the remote

Local-only check: `http://127.0.0.1:8787/` on the Mac.

## Protocol sketch

| Endpoint | Auth | Purpose |
|----------|------|---------|
| `GET /` | no | Remote HTML |
| `GET /api/health` | no | Liveness |
| `POST /api/pair` `{"token"}` | pairing token | Validate / receive access token |
| `GET /api/status?token=` | token | Snapshot status JSON |
| `POST /api/command?token=` | token | `{"op":"play\|pause\|toggle\|seek\|seekBy",...}` |
| `WS /ws?token=` | token | Bidirectional commands + `{"type":"status",...}` pushes |

## Smoke test

```bash
MPM_CINEMALINK_SMOKE=1 $(swift build -c debug --show-bin-path)/MediaPlayerMac
# expects: CINEMALINK_SMOKE OK ...
```

## Security

- Bind is LAN-facing; protect with the pairing token
- Do **not** port-forward or expose to the internet
- Regenerate the token if a device should be revoked (Phase 1: one shared token)

## Later phases

Full media controls, React/TypeScript PWA, QR pairing overlay — see project CinemaLink plan.
