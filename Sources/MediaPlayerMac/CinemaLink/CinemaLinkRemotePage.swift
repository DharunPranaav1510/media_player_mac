import Foundation

enum CinemaLinkRemotePage {
    /// CinemaLink handset UI — full transport + tracks, served by the LAN control server.
    static let html: String = #"""
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-title" content="CinemaLink">
<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
<meta name="theme-color" content="#0b0a09">
<title>CinemaLink</title>
<link rel="preconnect" href="https://fonts.bunny.net">
<link href="https://fonts.bunny.net/css?family=syne:600,700,800|manrope:400,500,600,700" rel="stylesheet">
<style>
  :root {
    color-scheme: dark;
    --bg: #0b0a09;
    --bg-elev: #141210;
    --fg: #f3ebe0;
    --muted: #9a9084;
    --line: rgba(243, 235, 224, 0.10);
    --amber: #d4a15a;
    --amber-dim: rgba(212, 161, 90, 0.16);
    --danger: #d96b5c;
    --ok: #7aab7e;
    --radius: 18px;
    --font-display: "Syne", sans-serif;
    --font-body: "Manrope", sans-serif;
  }
  * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }
  html, body { height: 100%; }
  body {
    margin: 0;
    min-height: 100dvh;
    font-family: var(--font-body);
    color: var(--fg);
    background:
      radial-gradient(900px 520px at 50% -8%, #2a2118 0%, transparent 58%),
      radial-gradient(700px 400px at 100% 100%, #1a1510 0%, transparent 45%),
      var(--bg);
    padding:
      max(18px, env(safe-area-inset-top))
      18px
      max(22px, env(safe-area-inset-bottom));
  }
  body::before {
    content: "";
    pointer-events: none;
    position: fixed; inset: 0;
    opacity: 0.045;
    background-image: url("data:image/svg+xml,%3Csvg viewBox='0 0 200 200' xmlns='http://www.w3.org/2000/svg'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='0.85' numOctaves='4' stitchTiles='stitch'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23n)'/%3E%3C/svg%3E");
    z-index: 0;
  }
  .shell {
    position: relative; z-index: 1;
    width: min(420px, 100%);
    margin: 0 auto;
    animation: rise 520ms cubic-bezier(.2,.8,.2,1) both;
  }
  @keyframes rise {
    from { opacity: 0; transform: translateY(14px); }
    to { opacity: 1; transform: none; }
  }
  @keyframes softPulse {
    0%, 100% { opacity: 0.55; }
    50% { opacity: 1; }
  }

  .brand {
    font-family: var(--font-display);
    font-weight: 800;
    font-size: clamp(2rem, 8vw, 2.55rem);
    letter-spacing: -0.03em;
    line-height: 0.95;
    margin: 0 0 6px;
  }
  .brand span { color: var(--amber); }
  .lede {
    margin: 0 0 22px;
    color: var(--muted);
    font-size: 0.95rem;
    line-height: 1.45;
    max-width: 28ch;
  }

  .conn {
    display: inline-flex; align-items: center; gap: 8px;
    font-size: 0.78rem; font-weight: 600;
    color: var(--muted);
    letter-spacing: 0.02em;
    margin-bottom: 18px;
  }
  .conn i {
    width: 7px; height: 7px; border-radius: 50%;
    background: var(--muted);
    display: inline-block;
  }
  .conn.live i { background: var(--ok); animation: softPulse 2.2s ease-in-out infinite; }
  .conn.bad { color: var(--danger); }
  .conn.bad i { background: var(--danger); animation: none; }

  /* Pairing */
  .pair-panel { display: none; flex-direction: column; gap: 14px; padding-top: 28px; }
  .pair-panel.show { display: flex; }
  .field {
    width: 100%;
    border: 1px solid var(--line);
    background: rgba(255,255,255,0.03);
    color: var(--fg);
    border-radius: 14px;
    padding: 16px 16px;
    font: 600 1rem/1.2 var(--font-body);
    outline: none;
  }
  .field:focus { border-color: rgba(212,161,90,0.55); }
  .field::placeholder { color: #6f675d; font-weight: 500; }

  button {
    appearance: none;
    border: 1px solid var(--line);
    background: var(--bg-elev);
    color: var(--fg);
    border-radius: 14px;
    font-family: var(--font-body);
    font-weight: 650;
    font-size: 0.95rem;
    padding: 14px 14px;
    touch-action: manipulation;
    transition: transform 90ms ease, background 140ms ease, border-color 140ms ease;
  }
  button:active { transform: scale(0.97); }
  button:disabled { opacity: 0.35; }
  button.amber {
    background: var(--amber);
    color: #1a1208;
    border-color: transparent;
  }
  button.ghost { background: transparent; }
  button.chip {
    padding: 10px 12px;
    font-size: 0.82rem;
    border-radius: 999px;
  }
  button.chip.on {
    background: var(--amber-dim);
    border-color: rgba(212,161,90,0.45);
    color: var(--amber);
  }
  button.track {
    width: 100%;
    text-align: left;
    padding: 12px 14px;
    border-radius: 12px;
    font-weight: 600;
    font-size: 0.9rem;
  }
  button.track.on {
    background: var(--amber-dim);
    border-color: rgba(212,161,90,0.4);
  }
  button.track small {
    display: block;
    color: var(--muted);
    font-weight: 500;
    font-size: 0.75rem;
    margin-top: 2px;
  }

  .remote { display: none; }
  .remote.show { display: block; }

  .now {
    margin-bottom: 8px;
  }
  .now .title {
    font-family: var(--font-display);
    font-weight: 700;
    font-size: 1.55rem;
    letter-spacing: -0.02em;
    line-height: 1.15;
    min-height: 1.15em;
  }
  .now .meta {
    margin-top: 6px;
    color: var(--muted);
    font-size: 0.9rem;
    min-height: 1.2em;
  }
  .signal {
    margin-top: 8px;
    color: #7d7469;
    font-size: 0.75rem;
    letter-spacing: 0.01em;
    min-height: 1em;
  }

  .scrub { margin: 18px 0 6px; }
  .times {
    display: flex; justify-content: space-between;
    font-variant-numeric: tabular-nums;
    color: var(--muted);
    font-size: 0.78rem;
    font-weight: 600;
    margin-bottom: 8px;
  }
  input[type=range] {
    -webkit-appearance: none; appearance: none;
    width: 100%; height: 28px; background: transparent; margin: 0;
  }
  input[type=range]::-webkit-slider-runnable-track {
    height: 4px; border-radius: 99px;
    background: linear-gradient(90deg, var(--amber) var(--p, 0%), rgba(243,235,224,0.14) var(--p, 0%));
  }
  input[type=range]::-webkit-slider-thumb {
    -webkit-appearance: none;
    width: 16px; height: 16px; border-radius: 50%;
    background: var(--fg);
    margin-top: -6px;
    border: none;
  }

  .transport {
    display: grid;
    grid-template-columns: 1fr 1fr 1.35fr 1fr 1fr;
    gap: 8px;
    margin: 18px 0 10px;
  }
  .transport button {
    min-height: 56px;
    font-size: 0.92rem;
  }
  .transport .play {
    background: var(--fg);
    color: #120f0c;
    border-color: transparent;
    font-family: var(--font-display);
    font-weight: 800;
    font-size: 1.05rem;
    letter-spacing: 0.02em;
  }
  .skip-row {
    display: grid;
    grid-template-columns: repeat(4, 1fr);
    gap: 8px;
    margin-bottom: 18px;
  }
  .skip-row button { min-height: 46px; color: var(--muted); }

  .vol {
    display: grid;
    grid-template-columns: 56px 1fr 56px 56px;
    gap: 8px;
    align-items: center;
    margin-bottom: 16px;
  }
  .vol button { min-height: 48px; }
  .vol .readout {
    text-align: center;
    font-variant-numeric: tabular-nums;
    font-weight: 700;
    font-size: 0.95rem;
    color: var(--muted);
  }

  .section {
    margin-top: 8px;
    padding-top: 16px;
    border-top: 1px solid var(--line);
  }
  .section h2 {
    margin: 0 0 10px;
    font-family: var(--font-display);
    font-size: 0.95rem;
    font-weight: 700;
    letter-spacing: 0.04em;
    text-transform: uppercase;
    color: var(--muted);
  }
  .row {
    display: flex; flex-wrap: wrap; gap: 8px;
    margin-bottom: 10px;
  }
  .tracks { display: flex; flex-direction: column; gap: 6px; }
  .empty {
    color: #6f675d;
    font-size: 0.85rem;
    padding: 4px 0 8px;
  }
  .hint {
    margin-top: 18px;
    text-align: center;
    color: #6a6258;
    font-size: 0.75rem;
  }
  .err {
    color: var(--danger);
    font-size: 0.85rem;
    min-height: 1.2em;
  }
</style>
</head>
<body>
  <div class="shell">
    <div class="pair-panel" id="pair">
      <h1 class="brand">Cinema<span>Link</span></h1>
      <p class="lede">Control the Mac player from this phone. Video stays on the TV.</p>
      <input class="field" id="tokenInput" type="text" autocomplete="off" autocapitalize="off" spellcheck="false" placeholder="Pairing token from Mac Settings">
      <button class="amber" id="pairBtn">Connect</button>
      <div class="err" id="pairStatus"></div>
    </div>

    <div class="remote" id="remote">
      <h1 class="brand">Cinema<span>Link</span></h1>
      <div class="conn" id="conn"><i></i><span id="connText">Connecting…</span></div>

      <div class="now">
        <div class="title" id="title">Nothing playing</div>
        <div class="meta" id="meta"></div>
        <div class="signal" id="signal"></div>
      </div>

      <div class="scrub">
        <div class="times"><span id="pos">0:00</span><span id="dur">0:00</span></div>
        <input type="range" id="scrub" min="0" max="1000" value="0" step="1" aria-label="Seek">
      </div>

      <div class="transport">
        <button type="button" id="prev" aria-label="Previous">Prev</button>
        <button type="button" data-delta="-10" aria-label="Back 10 seconds">−10</button>
        <button type="button" class="play" id="playPause">Play</button>
        <button type="button" data-delta="10" aria-label="Forward 10 seconds">+10</button>
        <button type="button" id="next" aria-label="Next">Next</button>
      </div>
      <div class="skip-row">
        <button type="button" data-delta="-30">−30</button>
        <button type="button" data-delta="-5">−5</button>
        <button type="button" data-delta="5">+5</button>
        <button type="button" data-delta="30">+30</button>
      </div>

      <div class="vol">
        <button type="button" id="volDown" aria-label="Volume down">−</button>
        <div class="readout" id="volRead">100%</div>
        <button type="button" id="volUp" aria-label="Volume up">+</button>
        <button type="button" id="mute" aria-label="Mute">Mute</button>
      </div>

      <div class="section">
        <h2>Speed</h2>
        <div class="row" id="speeds">
          <button type="button" class="chip" data-speed="0.75">0.75×</button>
          <button type="button" class="chip" data-speed="1">1×</button>
          <button type="button" class="chip" data-speed="1.25">1.25×</button>
          <button type="button" class="chip" data-speed="1.5">1.5×</button>
          <button type="button" class="chip" data-speed="2">2×</button>
        </div>
        <div class="row">
          <button type="button" class="ghost" id="fullscreen">Fullscreen</button>
          <button type="button" class="ghost" id="stop">Stop</button>
        </div>
      </div>

      <div class="section">
        <h2>Audio</h2>
        <div class="row">
          <button type="button" class="chip" id="cycleAudio">Cycle</button>
          <button type="button" class="chip" data-adelay="-0.1">Delay −</button>
          <button type="button" class="chip" data-adelay="0.1">Delay +</button>
        </div>
        <div class="tracks" id="audioTracks"><div class="empty">No audio tracks yet</div></div>
      </div>

      <div class="section">
        <h2>Subtitles</h2>
        <div class="row">
          <button type="button" class="chip" id="cycleSub">Cycle</button>
          <button type="button" class="chip" id="subOff">Off</button>
          <button type="button" class="chip" data-sdelay="-0.1">Delay −</button>
          <button type="button" class="chip" data-sdelay="0.1">Delay +</button>
        </div>
        <div class="tracks" id="subTracks"><div class="empty">No subtitle tracks yet</div></div>
      </div>

      <p class="hint">Local Wi‑Fi only · video stays on the Mac</p>
      <div class="err" id="status"></div>
    </div>
  </div>

<script>
(() => {
  const params = new URLSearchParams(location.search);
  let token = localStorage.getItem("cinemalinkToken") || params.get("token") || "";
  let ws = null;
  let scrubbing = false;
  let status = {
    paused: true, idle: true, position: 0, duration: 0, title: "",
    artist: null, album: null, volume: 100, muted: false, speed: 1,
    hasVideo: false, audioInfo: "", videoInfo: "",
    subDelay: 0, audioDelay: 0, audioTracks: [], subtitleTracks: []
  };

  const $ = (id) => document.getElementById(id);
  const pair = $("pair"), remote = $("remote"), tokenInput = $("tokenInput");
  const title = $("title"), meta = $("meta"), signal = $("signal");
  const pos = $("pos"), dur = $("dur"), scrub = $("scrub");
  const playPause = $("playPause"), conn = $("conn"), connText = $("connText");
  const volRead = $("volRead"), muteBtn = $("mute");
  const audioTracksEl = $("audioTracks"), subTracksEl = $("subTracks");
  const statusEl = $("status");

  function clock(s) {
    s = Math.max(0, Math.floor(s || 0));
    const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), sec = s % 60;
    if (h > 0) return h + ":" + String(m).padStart(2,"0") + ":" + String(sec).padStart(2,"0");
    return m + ":" + String(sec).padStart(2,"0");
  }

  function nearestSpeed(v) {
    const opts = [0.75, 1, 1.25, 1.5, 2];
    return opts.reduce((a, b) => Math.abs(b - v) < Math.abs(a - v) ? b : a, 1);
  }

  function renderTracks(el, tracks, kind) {
    if (!tracks || !tracks.length) {
      el.innerHTML = '<div class="empty">No ' + kind + ' tracks yet</div>';
      return;
    }
    el.innerHTML = "";
    tracks.forEach((t) => {
      const b = document.createElement("button");
      b.type = "button";
      b.className = "track" + (t.selected ? " on" : "");
      b.innerHTML = escapeHtml(t.title || ("Track " + t.id))
        + (t.lang ? "<small>" + escapeHtml(String(t.lang).toUpperCase()) + "</small>" : "");
      b.onclick = () => send({
        op: kind === "audio" ? "selectAudio" : "selectSubtitle",
        trackId: t.id
      });
      el.appendChild(b);
    });
  }

  function escapeHtml(s) {
    return String(s).replace(/[&<>"']/g, (c) => ({
      "&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"
    }[c]));
  }

  function render() {
    title.textContent = status.title || (status.idle ? "Nothing playing" : "Playing");
    meta.textContent = [status.artist, status.album].filter(Boolean).join(" · ");
    const bits = [];
    if (status.videoInfo) bits.push(status.videoInfo);
    if (status.audioInfo) bits.push(status.audioInfo);
    if (status.subDelay) bits.push("Sub " + (status.subDelay > 0 ? "+" : "") + status.subDelay.toFixed(1) + "s");
    if (status.audioDelay) bits.push("Audio " + (status.audioDelay > 0 ? "+" : "") + status.audioDelay.toFixed(1) + "s");
    signal.textContent = bits.join("  ·  ");

    pos.textContent = clock(status.position);
    dur.textContent = clock(status.duration);
    playPause.textContent = status.paused ? "Play" : "Pause";

    const pct = status.duration > 0 ? (status.position / status.duration) * 100 : 0;
    scrub.style.setProperty("--p", pct + "%");
    if (!scrubbing && status.duration > 0) {
      scrub.value = Math.round((status.position / status.duration) * 1000);
    }

    volRead.textContent = Math.round(status.volume) + "%";
    muteBtn.textContent = status.muted ? "Unmute" : "Mute";
    muteBtn.classList.toggle("on", !!status.muted);

    const ns = nearestSpeed(status.speed || 1);
    document.querySelectorAll("#speeds [data-speed]").forEach((b) => {
      b.classList.toggle("on", Number(b.dataset.speed) === ns);
    });

    renderTracks(audioTracksEl, status.audioTracks, "audio");
    renderTracks(subTracksEl, status.subtitleTracks, "subtitle");
  }

  function setConn(text, bad) {
    connText.textContent = text;
    conn.classList.toggle("live", !bad && text.toLowerCase().includes("connected"));
    conn.classList.toggle("bad", !!bad);
    statusEl.textContent = bad ? (typeof bad === "string" ? bad : "") : "";
  }

  function send(obj) {
    if (ws && ws.readyState === 1) ws.send(JSON.stringify(obj));
  }

  function connect() {
    if (!token) { showPair("Enter the pairing token from the Mac."); return; }
    localStorage.setItem("cinemalinkToken", token);
    pair.classList.remove("show");
    remote.classList.add("show");
    setConn("Connecting…");

    const proto = location.protocol === "https:" ? "wss:" : "ws:";
    const url = proto + "//" + location.host + "/ws?token=" + encodeURIComponent(token);
    if (ws) try { ws.close(); } catch (_) {}
    ws = new WebSocket(url);
    ws.onopen = () => setConn("Connected · same Wi‑Fi");
    ws.onclose = () => setConn("Disconnected", "Reconnect from Play, or re-pair.");
    ws.onerror = () => setConn("Connection error", "Check Wi‑Fi and the pairing token.");
    ws.onmessage = (ev) => {
      try {
        const msg = JSON.parse(ev.data);
        if (msg.type === "status") { status = Object.assign(status, msg); render(); }
        else if (msg.type === "error") setConn("Connected · same Wi‑Fi", msg.message || "Error");
      } catch (_) {}
    };
  }

  function showPair(msg) {
    remote.classList.remove("show");
    pair.classList.add("show");
    tokenInput.value = token;
    $("pairStatus").textContent = msg || "";
  }

  $("pairBtn").onclick = () => {
    token = tokenInput.value.trim();
    if (!token) { $("pairStatus").textContent = "Token required."; return; }
    connect();
  };

  playPause.onclick = () => {
    if (!ws || ws.readyState !== 1) { connect(); return; }
    send({ op: "toggle" });
  };
  $("prev").onclick = () => send({ op: "previous" });
  $("next").onclick = () => send({ op: "next" });
  $("volDown").onclick = () => send({ op: "volumeBy", delta: -5 });
  $("volUp").onclick = () => send({ op: "volumeBy", delta: 5 });
  muteBtn.onclick = () => send({ op: "mute" });
  $("fullscreen").onclick = () => send({ op: "fullscreen" });
  $("stop").onclick = () => send({ op: "stop" });
  $("cycleAudio").onclick = () => send({ op: "cycleAudio" });
  $("cycleSub").onclick = () => send({ op: "cycleSubtitle" });
  $("subOff").onclick = () => send({ op: "selectSubtitle", trackId: null });

  document.querySelectorAll("[data-delta]").forEach((btn) => {
    btn.onclick = () => send({ op: "seekBy", delta: Number(btn.dataset.delta) });
  });
  document.querySelectorAll("[data-speed]").forEach((btn) => {
    btn.onclick = () => send({ op: "speed", value: Number(btn.dataset.speed) });
  });
  document.querySelectorAll("[data-sdelay]").forEach((btn) => {
    btn.onclick = () => send({ op: "subDelayBy", delta: Number(btn.dataset.sdelay) });
  });
  document.querySelectorAll("[data-adelay]").forEach((btn) => {
    btn.onclick = () => send({ op: "audioDelayBy", delta: Number(btn.dataset.adelay) });
  });

  scrub.addEventListener("pointerdown", () => { scrubbing = true; });
  const commitScrub = () => {
    scrubbing = false;
    if (status.duration > 0) {
      send({ op: "seek", position: (Number(scrub.value) / 1000) * status.duration });
    }
  };
  scrub.addEventListener("pointerup", commitScrub);
  scrub.addEventListener("change", commitScrub);
  scrub.addEventListener("input", () => {
    const pct = (Number(scrub.value) / 1000) * 100;
    scrub.style.setProperty("--p", pct + "%");
    if (status.duration > 0) {
      pos.textContent = clock((Number(scrub.value) / 1000) * status.duration);
    }
  });

  if (token) connect(); else showPair();
})();
</script>
</body>
</html>
"""#
}
