# CinemaLink

Local-network remote for this Mac player. Video stays on the Mac → HDMI path; the phone only sends commands and receives status.

## What’s included

- In-process LAN HTTP + WebSocket server (Swift `Network.framework`), default port **8787**
- Pairing token (Settings → CinemaLink)
- Handset web remote:
  - Play / pause, prev / next, stop
  - Seek (±5 / ±10 / ±30) + timeline scrubber
  - Volume / mute, speed, fullscreen
  - Audio track list + cycle + delay
  - Subtitle track list + off + cycle + delay
- Commands call `AppModel` directly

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
| `POST /api/command?token=` | token | Command JSON |
| `WS /ws?token=` | token | Commands + `{"type":"status",...}` pushes |

### Commands (`op`)

`play` `pause` `toggle` `seek` `seekBy` `volume` `volumeBy` `mute` `speed` `next` `previous` `stop` `fullscreen` `selectAudio` `selectSubtitle` `cycleAudio` `cycleSubtitle` `subDelayBy` `audioDelayBy`

Examples:

```json
{"op":"seekBy","delta":10}
{"op":"volume","value":80}
{"op":"selectSubtitle","trackId":2}
{"op":"selectSubtitle","trackId":null}
{"op":"speed","value":1.25}
```

## Smoke test

```bash
MPM_CINEMALINK_SMOKE=1 $(swift build -c debug --show-bin-path)/MediaPlayerMac
# expects: CINEMALINK_SMOKE OK ...
```

## Security

- Bind is LAN-facing; protect with the pairing token
- Do **not** port-forward or expose to the internet
- Regenerate the token if a device should be revoked (shared token for now)

## Later

QR pairing overlay, React/TypeScript PWA polish, optional native app — see project CinemaLink plan.
