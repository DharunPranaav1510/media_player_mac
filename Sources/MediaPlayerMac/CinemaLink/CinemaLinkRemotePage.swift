import Foundation

enum CinemaLinkRemotePage {
    /// Minimal Phase 1 remote (play / pause / seek). Served by the LAN control server.
    static let html: String = #"""
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
<title>CinemaLink</title>
<style>
  :root {
    color-scheme: dark;
    --bg: #0e1016;
    --fg: #f2f4f8;
    --muted: #9aa3b5;
    --accent: #6ea8fe;
    --btn: #1c2230;
    --btn-border: #2a3344;
    --danger: #ff6b6b;
  }
  * { box-sizing: border-box; }
  body {
    margin: 0; min-height: 100dvh;
    font-family: ui-rounded, system-ui, -apple-system, sans-serif;
    background: radial-gradient(1200px 600px at 50% -10%, #1a2440 0%, var(--bg) 55%);
    color: var(--fg);
    display: flex; flex-direction: column; align-items: stretch;
    padding: max(16px, env(safe-area-inset-top)) 16px max(24px, env(safe-area-inset-bottom));
  }
  h1 { font-size: 1.1rem; font-weight: 650; letter-spacing: 0.02em; margin: 0 0 4px; }
  .sub { color: var(--muted); font-size: 0.85rem; margin-bottom: 18px; }
  .card {
    background: rgba(255,255,255,0.04);
    border: 1px solid rgba(255,255,255,0.08);
    border-radius: 18px;
    padding: 18px;
    max-width: 480px; width: 100%; margin: 0 auto;
  }
  .title { font-size: 1.35rem; font-weight: 650; line-height: 1.25; min-height: 1.25em; }
  .meta { color: var(--muted); font-size: 0.9rem; margin-top: 4px; min-height: 1.2em; }
  .times { display: flex; justify-content: space-between; font-variant-numeric: tabular-nums;
           color: var(--muted); font-size: 0.8rem; margin-top: 16px; }
  input[type=range] { width: 100%; margin: 8px 0 0; accent-color: var(--accent); }
  .row { display: flex; gap: 10px; flex-wrap: wrap; justify-content: center; margin-top: 18px; }
  button {
    appearance: none; border: 1px solid var(--btn-border); background: var(--btn); color: var(--fg);
    border-radius: 14px; padding: 14px 16px; font-size: 1rem; font-weight: 600; min-width: 64px;
    touch-action: manipulation;
  }
  button.primary { background: var(--accent); color: #0b1220; border-color: transparent; min-width: 96px; }
  button:active { transform: scale(0.97); }
  .pair {
    max-width: 480px; width: 100%; margin: 40px auto 0; display: none; flex-direction: column; gap: 10px;
  }
  .pair.show { display: flex; }
  .pair input {
    font-size: 1rem; padding: 14px 16px; border-radius: 12px; border: 1px solid var(--btn-border);
    background: var(--btn); color: var(--fg);
  }
  .status { text-align: center; color: var(--muted); font-size: 0.8rem; margin-top: 14px; min-height: 1.2em; }
  .status.err { color: var(--danger); }
  .hidden { display: none !important; }
</style>
</head>
<body>
  <div class="pair" id="pair">
    <h1>CinemaLink</h1>
    <p class="sub">Enter the pairing token from the Mac player Settings → CinemaLink.</p>
    <input id="tokenInput" type="text" autocomplete="off" autocapitalize="off" spellcheck="false" placeholder="Pairing token">
    <button class="primary" id="pairBtn">Connect</button>
    <div class="status" id="pairStatus"></div>
  </div>

  <div class="card hidden" id="remote">
    <h1>CinemaLink</h1>
    <p class="sub" id="conn">Connecting…</p>
    <div class="title" id="title">—</div>
    <div class="meta" id="meta"></div>
    <div class="times"><span id="pos">0:00</span><span id="dur">0:00</span></div>
    <input type="range" id="scrub" min="0" max="1000" value="0" step="1">
    <div class="row">
      <button data-delta="-30">−30</button>
      <button data-delta="-10">−10</button>
      <button data-delta="-5">−5</button>
      <button class="primary" id="playPause">Play</button>
      <button data-delta="5">+5</button>
      <button data-delta="10">+10</button>
      <button data-delta="30">+30</button>
    </div>
    <div class="status" id="status"></div>
  </div>

<script>
(() => {
  const params = new URLSearchParams(location.search);
  let token = localStorage.getItem("cinemalinkToken") || params.get("token") || "";
  let ws = null;
  let status = { paused: true, idle: true, position: 0, duration: 0, title: "", artist: null, album: null };
  let scrubbing = false;

  const $ = (id) => document.getElementById(id);
  const pair = $("pair"), remote = $("remote"), tokenInput = $("tokenInput");
  const title = $("title"), meta = $("meta"), pos = $("pos"), dur = $("dur");
  const scrub = $("scrub"), playPause = $("playPause"), conn = $("conn"), statusEl = $("status");

  function clock(s) {
    s = Math.max(0, Math.floor(s || 0));
    const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), sec = s % 60;
    if (h > 0) return h + ":" + String(m).padStart(2,"0") + ":" + String(sec).padStart(2,"0");
    return m + ":" + String(sec).padStart(2,"0");
  }

  function render() {
    title.textContent = status.title || (status.idle ? "Nothing playing" : "Playing");
    meta.textContent = [status.artist, status.album].filter(Boolean).join(" · ");
    pos.textContent = clock(status.position);
    dur.textContent = clock(status.duration);
    playPause.textContent = status.paused ? "Play" : "Pause";
    if (!scrubbing && status.duration > 0) {
      scrub.value = Math.round((status.position / status.duration) * 1000);
    }
  }

  function setConn(text, err) {
    conn.textContent = text;
    statusEl.textContent = err || "";
    statusEl.className = "status" + (err ? " err" : "");
  }

  function send(obj) {
    if (ws && ws.readyState === 1) ws.send(JSON.stringify(obj));
  }

  function connect() {
    if (!token) { showPair("Enter the pairing token from the Mac."); return; }
    localStorage.setItem("cinemalinkToken", token);
    pair.classList.remove("show");
    remote.classList.remove("hidden");
    setConn("Connecting…");

    const proto = location.protocol === "https:" ? "wss:" : "ws:";
    const url = proto + "//" + location.host + "/ws?token=" + encodeURIComponent(token);
    if (ws) try { ws.close(); } catch (_) {}
    ws = new WebSocket(url);
    ws.onopen = () => setConn("Connected · local only");
    ws.onclose = () => setConn("Disconnected", "Tap Play/Pause to reconnect, or re-pair.");
    ws.onerror = () => setConn("Connection error", "Check Wi‑Fi and pairing token.");
    ws.onmessage = (ev) => {
      try {
        const msg = JSON.parse(ev.data);
        if (msg.type === "status") { status = msg; render(); }
        else if (msg.type === "error") setConn("Connected", msg.message || "Error");
      } catch (_) {}
    };
  }

  function showPair(msg) {
    remote.classList.add("hidden");
    pair.classList.add("show");
    tokenInput.value = token;
    $("pairStatus").textContent = msg || "";
    $("pairStatus").className = "status" + (msg ? " err" : "");
  }

  $("pairBtn").onclick = () => {
    token = tokenInput.value.trim();
    if (!token) { $("pairStatus").textContent = "Token required."; $("pairStatus").className = "status err"; return; }
    connect();
  };

  playPause.onclick = () => {
    if (!ws || ws.readyState !== 1) { connect(); return; }
    send({ op: "toggle" });
  };

  document.querySelectorAll("[data-delta]").forEach((btn) => {
    btn.onclick = () => send({ op: "seekBy", delta: Number(btn.dataset.delta) });
  });

  scrub.addEventListener("pointerdown", () => { scrubbing = true; });
  scrub.addEventListener("pointerup", () => {
    scrubbing = false;
    if (status.duration > 0) {
      send({ op: "seek", position: (Number(scrub.value) / 1000) * status.duration });
    }
  });
  scrub.addEventListener("change", () => {
    if (status.duration > 0) {
      send({ op: "seek", position: (Number(scrub.value) / 1000) * status.duration });
    }
  });

  if (token) connect(); else showPair();
})();
</script>
</body>
</html>
"""#
}
