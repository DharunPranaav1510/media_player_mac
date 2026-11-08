import Foundation

enum CinemaLinkRemotePage {
    /// Presentation shell for the CinemaLink handset. Control IDs / data-* / WS wiring preserved.
    static let html: String = #"""
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta name="color-scheme" content="light">
<meta name="theme-color" content="#F3F2EE">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-status-bar-style" content="default">
<meta name="apple-mobile-web-app-title" content="CinemaLink">
<link rel="apple-touch-icon" href="/apple-touch-icon.png">
<link rel="manifest" href="/manifest.webmanifest">
<title>CinemaLink</title>
<link rel="stylesheet" href="/tokens.css">
<link rel="stylesheet" href="/base.css">
<link rel="stylesheet" href="/components.css">
</head>
<body>
<svg xmlns="http://www.w3.org/2000/svg" style="display:none">
  <symbol id="i-link" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round">
    <path d="M10 14a5 5 0 0 0 7.07 0l1.41-1.41a5 5 0 0 0-7.07-7.07L10 7"/>
    <path d="M14 10a5 5 0 0 0-7.07 0L5.5 11.43a5 5 0 0 0 7.07 7.07L14 17"/>
  </symbol>
  <symbol id="i-play" viewBox="0 0 24 24" fill="currentColor"><path d="M8 5.14v13.72a1 1 0 0 0 1.5.86l11-6.86a1 1 0 0 0 0-1.72l-11-6.86a1 1 0 0 0-1.5.86z"/></symbol>
  <symbol id="i-pause" viewBox="0 0 24 24" fill="currentColor"><path d="M7 5h3a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1zm7 0h3a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1h-3a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1z"/></symbol>
  <symbol id="i-skip-back" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><polygon points="19 20 9 12 19 4 19 20"/><line x1="5" y1="19" x2="5" y2="5"/></symbol>
  <symbol id="i-skip-forward" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><polygon points="5 4 15 12 5 20 5 4"/><line x1="19" y1="5" x2="19" y2="19"/></symbol>
  <symbol id="i-back-10" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><path d="M9 14l-4-4 4-4"/><path d="M5 10h8a5 5 0 1 1 0 10H9"/><text x="11" y="16.5" font-size="7" font-family="-apple-system,system-ui,sans-serif" font-weight="700" fill="currentColor" stroke="none">10</text></symbol>
  <symbol id="i-fwd-10" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><path d="M15 14l4-4-4-4"/><path d="M19 10H11a5 5 0 1 0 0 10h4"/><text x="7.5" y="16.5" font-size="7" font-family="-apple-system,system-ui,sans-serif" font-weight="700" fill="currentColor" stroke="none">10</text></symbol>
  <symbol id="i-vol" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path d="M15.54 8.46a5 5 0 0 1 0 7.07"/><path d="M19.07 4.93a10 10 0 0 1 0 14.14"/></symbol>
  <symbol id="i-vol-x" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><line x1="23" y1="9" x2="17" y2="15"/><line x1="17" y1="9" x2="23" y2="15"/></symbol>
  <symbol id="i-minus" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round"><line x1="5" y1="12" x2="19" y2="12"/></symbol>
  <symbol id="i-plus" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round"><line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/></symbol>
  <symbol id="i-maximize" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><path d="M8 3H5a2 2 0 0 0-2 2v3"/><path d="M16 3h3a2 2 0 0 1 2 2v3"/><path d="M8 21H5a2 2 0 0 1-2-2v-3"/><path d="M16 21h3a2 2 0 0 0 2-2v-3"/></symbol>
  <symbol id="i-square" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><rect x="5" y="5" width="14" height="14" rx="2"/></symbol>
  <symbol id="i-refresh" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 1 1-2.6-6.3"/><polyline points="21 3 21 9 15 9"/></symbol>
  <symbol id="i-check" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.25" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"/></symbol>
  <symbol id="i-chevron" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 12 15 18 9"/></symbol>
  <symbol id="i-wifi" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.55a11 11 0 0 1 14.08 0"/><path d="M1.42 9a16 16 0 0 1 21.16 0"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><circle cx="12" cy="20" r="1" fill="currentColor" stroke="none"/></symbol>
  <symbol id="i-alert" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></symbol>
  <symbol id="i-audio" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><path d="M9 18V5l12-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="18" cy="16" r="3"/></symbol>
  <symbol id="i-captions" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="5" width="18" height="14" rx="2"/><path d="M7 15h4M13 15h4M7 11h2M12 11h5"/></symbol>
</svg>

<div class="pair-root" id="pair">
  <div class="pair-card">
    <div class="pair-card__brand">
      <svg aria-hidden="true"><use href="#i-link"/></svg>
      <span>CinemaLink</span>
    </div>
    <p class="pair-card__lede">Control the Mac player from this device. Video stays on the TV.</p>
    <label class="label" for="tokenInput">Token</label>
    <input class="field" id="tokenInput" type="text" autocomplete="off" autocapitalize="none" autocorrect="off" spellcheck="false" enterkeyhint="go" placeholder="Pairing token from Mac Settings">
    <div class="inline-alert" id="pairAlert" role="alert">
      <div class="inline-alert__inner"><div class="inline-alert__body"><svg aria-hidden="true"><use href="#i-alert"/></svg><span id="pairStatus"></span></div></div>
    </div>
    <div class="pair-card__actions">
      <button type="button" class="btn btn--filled btn--block" id="pairBtn">
        <span class="spinner" id="pairSpinner" hidden></span>
        <span>Connect</span>
      </button>
    </div>
  </div>
</div>

<div class="remote-root" id="remote">
  <header class="header">
    <div class="header__brand">
      <svg aria-hidden="true"><use href="#i-link"/></svg>
      <span>CinemaLink</span>
    </div>
    <div class="status-pill" id="conn" role="status" aria-live="polite">
      <i class="status-pill__dot" id="connDot"></i>
      <span id="connText">Connecting…</span>
    </div>
  </header>

  <div class="app-shell">
  <div class="app-root">
    <div class="remote-layout">
      <div class="pane-left">
        <section class="surface surface--player" aria-label="Player">
          <div class="now">
            <h1 class="now__title" id="title">Nothing playing</h1>
            <p class="now__meta is-hidden" id="meta"></p>
            <div class="now__chips" id="signal"></div>
          </div>

          <div class="timeline" id="timeline">
            <div class="timeline__hit" id="scrubHit">
              <input class="timeline__range" type="range" id="scrub" min="0" max="1000" value="0" step="1" aria-label="Seek">
            </div>
            <div class="timeline__times tabular">
              <span id="pos">0:00</span>
              <span id="dur">0:00</span>
            </div>
          </div>

          <div class="player-actions">
            <div class="transport" id="transport">
              <button type="button" class="icon-btn icon-btn--ghost" id="prev" aria-label="Previous">
                <svg aria-hidden="true"><use href="#i-skip-back"/></svg>
              </button>
              <button type="button" class="icon-btn icon-btn--sunken" data-delta="-10" aria-label="Back 10 seconds">
                <svg aria-hidden="true"><use href="#i-back-10"/></svg>
              </button>
              <button type="button" class="play-btn" id="playPause" aria-label="Play" aria-pressed="false">
                <span class="icon-layer is-active" data-icon="play"><svg aria-hidden="true"><use href="#i-play"/></svg></span>
                <span class="icon-layer" data-icon="pause"><svg aria-hidden="true"><use href="#i-pause"/></svg></span>
              </button>
              <button type="button" class="icon-btn icon-btn--sunken" data-delta="10" aria-label="Forward 10 seconds">
                <svg aria-hidden="true"><use href="#i-fwd-10"/></svg>
              </button>
              <button type="button" class="icon-btn icon-btn--ghost" id="next" aria-label="Next">
                <svg aria-hidden="true"><use href="#i-skip-forward"/></svg>
              </button>
            </div>

            <div class="skip-row" id="skipRow">
              <button type="button" class="skip-btn" data-delta="-30" aria-label="Back 30 seconds">−30s</button>
              <button type="button" class="skip-btn" data-delta="-5" aria-label="Back 5 seconds">−5s</button>
              <button type="button" class="skip-btn" data-delta="5" aria-label="Forward 5 seconds">+5s</button>
              <button type="button" class="skip-btn" data-delta="30" aria-label="Forward 30 seconds">+30s</button>
            </div>
          </div>
        </section>
      </div>

      <div class="pane-right">
        <section class="surface surface--controls" aria-label="Controls">
          <div class="controls-block">
            <div class="volume" id="volumeBlock">
              <button type="button" class="icon-btn icon-btn--outlined" id="mute" aria-label="Mute" aria-pressed="false">
                <svg data-vol-icon="on" aria-hidden="true"><use href="#i-vol"/></svg>
                <svg data-vol-icon="off" class="is-hidden" aria-hidden="true"><use href="#i-vol-x"/></svg>
              </button>
              <button type="button" class="icon-btn icon-btn--outlined" id="volDown" aria-label="Volume down 5 percent">
                <svg aria-hidden="true"><use href="#i-minus"/></svg>
              </button>
              <div class="volume__readout">
                <p class="volume__caption" id="volCaption">Volume</p>
                <p class="volume__value tabular" id="volRead">100%</p>
                <div class="volume__bar" aria-hidden="true"><span id="volBar"></span></div>
              </div>
              <button type="button" class="icon-btn icon-btn--outlined" id="volUp" aria-label="Volume up 5 percent">
                <svg aria-hidden="true"><use href="#i-plus"/></svg>
              </button>
            </div>
          </div>

          <div class="controls-block">
            <h2 class="section-label">Speed</h2>
            <div class="seg" id="speeds" role="radiogroup" aria-label="Playback speed">
              <div class="seg__pill" aria-hidden="true"></div>
              <button type="button" class="seg__btn" role="radio" data-speed="0.75" aria-checked="false">0.75×</button>
              <button type="button" class="seg__btn" role="radio" data-speed="1" aria-checked="false">1×</button>
              <button type="button" class="seg__btn" role="radio" data-speed="1.25" aria-checked="false">1.25×</button>
              <button type="button" class="seg__btn" role="radio" data-speed="1.5" aria-checked="false">1.5×</button>
              <button type="button" class="seg__btn" role="radio" data-speed="2" aria-checked="false">2×</button>
            </div>
          </div>

          <div class="controls-block">
            <div class="actions-row">
              <button type="button" class="btn btn--outlined" id="fullscreen">
                <svg aria-hidden="true"><use href="#i-maximize"/></svg>
                <span>Fullscreen</span>
              </button>
              <button type="button" class="btn btn--danger" id="stop">
                <svg aria-hidden="true"><use href="#i-square"/></svg>
                <span>Stop</span>
              </button>
            </div>
          </div>
        </section>

        <div class="tracks-grid">
          <section class="surface surface--tracks track-section" aria-label="Audio">
            <div class="track-section__head">
              <svg aria-hidden="true"><use href="#i-audio"/></svg>
              <div>
                <h2 class="track-section__title">Audio</h2>
                <p class="track-section__active" id="audioActive"></p>
              </div>
            </div>
            <div class="track-actions">
              <div class="track-actions__left">
                <button type="button" class="btn btn--outlined" id="cycleAudio" aria-label="Cycle audio track">
                  <svg aria-hidden="true"><use href="#i-refresh"/></svg>
                  <span>Cycle</span>
                </button>
              </div>
              <div class="stepper" aria-label="Audio delay">
                <button type="button" class="icon-btn icon-btn--outlined" data-adelay="-0.1" aria-label="Audio delay minus 0.1 seconds">
                  <svg aria-hidden="true"><use href="#i-minus"/></svg>
                </button>
                <div class="stepper__meta">
                  <span class="stepper__caption">Delay</span>
                  <span class="stepper__value tabular" id="audioDelayRead">0.0s</span>
                </div>
                <button type="button" class="icon-btn icon-btn--outlined" data-adelay="0.1" aria-label="Audio delay plus 0.1 seconds">
                  <svg aria-hidden="true"><use href="#i-plus"/></svg>
                </button>
              </div>
            </div>
            <div class="disclosure" id="audioDisclosure">
              <button type="button" class="disclosure__toggle" id="audioDisclosureBtn" aria-expanded="false" aria-controls="audioTracks">
                <span>Choose track <span class="disclosure__badge tabular" id="audioCount">0</span></span>
                <svg class="disclosure__chevron" aria-hidden="true"><use href="#i-chevron"/></svg>
              </button>
              <div class="disclosure__panel">
                <div class="disclosure__panel-inner">
                  <div class="track-list" id="audioTracks" role="radiogroup" aria-label="Audio tracks"></div>
                </div>
              </div>
            </div>
          </section>

          <section class="surface surface--tracks track-section" aria-label="Subtitles">
            <div class="track-section__head">
              <svg aria-hidden="true"><use href="#i-captions"/></svg>
              <div>
                <h2 class="track-section__title">Subtitles</h2>
                <p class="track-section__active" id="subActive"></p>
              </div>
            </div>
            <div class="track-actions">
              <div class="track-actions__left">
                <button type="button" class="btn btn--outlined" id="cycleSub" aria-label="Cycle subtitle track">
                  <svg aria-hidden="true"><use href="#i-refresh"/></svg>
                  <span>Cycle</span>
                </button>
                <button type="button" class="btn btn--outlined" id="subOff" aria-label="Turn subtitles off" aria-pressed="false">Off</button>
              </div>
              <div class="stepper" aria-label="Subtitle delay">
                <button type="button" class="icon-btn icon-btn--outlined" data-sdelay="-0.1" aria-label="Subtitle delay minus 0.1 seconds">
                  <svg aria-hidden="true"><use href="#i-minus"/></svg>
                </button>
                <div class="stepper__meta">
                  <span class="stepper__caption">Delay</span>
                  <span class="stepper__value tabular" id="subDelayRead">0.0s</span>
                </div>
                <button type="button" class="icon-btn icon-btn--outlined" data-sdelay="0.1" aria-label="Subtitle delay plus 0.1 seconds">
                  <svg aria-hidden="true"><use href="#i-plus"/></svg>
                </button>
              </div>
            </div>
            <div class="disclosure" id="subDisclosure">
              <button type="button" class="disclosure__toggle" id="subDisclosureBtn" aria-expanded="false" aria-controls="subTracks">
                <span>Choose track <span class="disclosure__badge tabular" id="subCount">0</span></span>
                <svg class="disclosure__chevron" aria-hidden="true"><use href="#i-chevron"/></svg>
              </button>
              <div class="disclosure__panel">
                <div class="disclosure__panel-inner">
                  <div class="track-list" id="subTracks" role="radiogroup" aria-label="Subtitle tracks"></div>
                </div>
              </div>
            </div>
          </section>
        </div>
      </div>

      <footer class="footer">
        <div class="inline-alert" id="statusAlert" role="alert">
          <div class="inline-alert__inner"><div class="inline-alert__body"><svg aria-hidden="true"><use href="#i-alert"/></svg><span id="status"></span></div></div>
        </div>
        <p class="footer__hint">
          <svg aria-hidden="true"><use href="#i-wifi"/></svg>
          <span>Local Wi‑Fi only · video stays on the Mac</span>
        </p>
      </footer>
    </div>
  </div>
  </div>
</div>

<script>
(() => {
  const params = new URLSearchParams(location.search);
  let token = localStorage.getItem("cinemalinkToken") || params.get("token") || "";
  let ws = null;
  let scrubbing = false;
  let connState = "connecting";
  let status = {
    paused: true, idle: true, position: 0, duration: 0, title: "",
    artist: null, album: null, volume: 100, muted: false, speed: 1,
    hasVideo: false, audioInfo: "", videoInfo: "",
    subDelay: 0, audioDelay: 0, audioTracks: [], subtitleTracks: [],
    selectedSubtitleId: null
  };

  const $ = (id) => document.getElementById(id);
  const pair = $("pair"), remote = $("remote"), tokenInput = $("tokenInput");
  const title = $("title"), meta = $("meta"), signal = $("signal");
  const pos = $("pos"), dur = $("dur"), scrub = $("scrub"), scrubHit = $("scrubHit");
  const playPause = $("playPause"), conn = $("conn"), connText = $("connText"), connDot = $("connDot");
  const volRead = $("volRead"), muteBtn = $("mute"), volumeBlock = $("volumeBlock");
  const audioTracksEl = $("audioTracks"), subTracksEl = $("subTracks");
  const statusEl = $("status"), pairStatus = $("pairStatus");
  const pairAlert = $("pairAlert"), statusAlert = $("statusAlert");
  const speeds = $("speeds");
  const SPEED_OPTS = [0.75, 1, 1.25, 1.5, 2];
  let lastAudioKey = "";
  let lastSubKey = "";
  let lastChipKey = "";
  let lastScrubBucket = -1;

  function clock(s) {
    s = Math.max(0, Math.floor(s || 0));
    const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), sec = s % 60;
    if (h > 0) return h + ":" + String(m).padStart(2,"0") + ":" + String(sec).padStart(2,"0");
    return m + ":" + String(sec).padStart(2,"0");
  }

  function escapeHtml(s) {
    return String(s).replace(/[&<>"']/g, (c) => ({
      "&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"
    }[c]));
  }

  function formatDelay(v) {
    const n = Number(v) || 0;
    const sign = n > 0 ? "+" : "";
    return sign + n.toFixed(1) + "s";
  }

  function setAlert(alertEl, textEl, msg) {
    textEl.textContent = msg || "";
    alertEl.classList.toggle("is-visible", !!(msg && String(msg).trim()));
  }

  function setConn(text, kind, errMsg) {
    connText.textContent = text;
    conn.classList.remove("is-connected", "is-connecting", "is-disconnected");
    connDot.classList.remove("is-pulse");
    const k = kind || "connecting";
    connState = k;
    conn.classList.add("is-" + k);
    if (k === "connecting") connDot.classList.add("is-pulse");
    remote.classList.toggle("is-inert", k !== "connected");
    setAlert(statusAlert, statusEl, errMsg || "");
  }

  function isWide() {
    return window.matchMedia("(min-width: 1024px)").matches;
  }

  function syncDisclosureDefaults() {
    const wide = isWide();
    ["audioDisclosure", "subDisclosure"].forEach((id) => {
      const el = $(id);
      if (!el) return;
      // Wide: expanded by default. Compact/Regular: collapsed unless user opened.
      if (wide && !el.dataset.userToggled) {
        el.classList.add("is-open");
        const btn = el.querySelector(".disclosure__toggle");
        if (btn) btn.setAttribute("aria-expanded", "true");
      }
    });
  }

  function bindDisclosure(disclosureId, btnId) {
    const el = $(disclosureId), btn = $(btnId);
    btn.addEventListener("click", () => {
      el.dataset.userToggled = "1";
      const open = !el.classList.contains("is-open");
      el.classList.toggle("is-open", open);
      btn.setAttribute("aria-expanded", open ? "true" : "false");
    });
  }

  function tracksKey(tracks) {
    return (tracks || []).map((t) => [t.id, t.title || "", t.lang || "", t.selected ? 1 : 0].join(":")).join("|");
  }

  function renderTracks(el, tracks, kind, prevKey) {
    const key = tracksKey(tracks);
    if (key === prevKey) {
      // Same track set — only sync selected styling without wiping DOM (prevents scroll jumps).
      const rows = el.querySelectorAll(".track-row");
      (tracks || []).forEach((t, i) => {
        const row = rows[i];
        if (!row) return;
        row.classList.toggle("is-selected", !!t.selected);
        row.setAttribute("aria-checked", t.selected ? "true" : "false");
      });
      return prevKey;
    }
    if (!tracks || !tracks.length) {
      el.innerHTML = '<p class="track-empty">No ' + kind + ' tracks yet</p>';
      return key;
    }
    el.innerHTML = "";
    tracks.forEach((t) => {
      const b = document.createElement("button");
      b.type = "button";
      b.className = "track-row" + (t.selected ? " is-selected" : "");
      b.setAttribute("role", "radio");
      b.setAttribute("aria-checked", t.selected ? "true" : "false");
      b.innerHTML = '<span class="track-row__label">' + escapeHtml(t.title || ("Track " + t.id)) +
        (t.lang ? " · " + escapeHtml(String(t.lang).toUpperCase()) : "") +
        '</span><span class="track-row__check" aria-hidden="true"><svg><use href="#i-check"></use></svg></span>';
      b.onclick = () => send({
        op: kind === "audio" ? "selectAudio" : "selectSubtitle",
        trackId: t.id
      });
      el.appendChild(b);
    });
    return key;
  }

  function renderChips() {
    const key = [status.videoInfo || "", status.audioInfo || "", status.subDelay || 0, status.audioDelay || 0].join("|");
    if (key === lastChipKey) return;
    lastChipKey = key;
    signal.innerHTML = "";
    const add = (text, emphasis) => {
      if (!text) return;
      const span = document.createElement("span");
      span.className = "chip" + (emphasis ? " chip--emphasis" : "");
      span.textContent = text;
      signal.appendChild(span);
    };
    add(status.videoInfo);
    add(status.audioInfo);
    if (status.subDelay) add("Sub " + formatDelay(status.subDelay), true);
    if (status.audioDelay) add("Audio " + formatDelay(status.audioDelay), true);
  }

  function render() {
    const empty = !!status.idle && !status.title;
    title.textContent = status.title || (status.idle ? "Nothing playing" : "Playing");
    title.classList.toggle("is-empty", empty || (!status.title && status.idle));

    const metaText = [status.artist, status.album].filter(Boolean).join(" · ");
    meta.textContent = metaText;
    meta.classList.toggle("is-hidden", !metaText);

    renderChips();

    if (!scrubbing) {
      pos.textContent = clock(status.position);
      const pct = status.duration > 0 ? (status.position / status.duration) * 100 : 0;
      scrub.style.setProperty("--progress", pct + "%");
      // Bucket scrubber updates (~0.5s) so iOS range input isn't rewritten every WS tick.
      const bucket = Math.floor((status.position || 0) * 2);
      if (bucket !== lastScrubBucket) {
        lastScrubBucket = bucket;
        if (status.duration > 0) scrub.value = Math.round((status.position / status.duration) * 1000);
      }
      scrub.setAttribute("aria-valuetext", clock(status.position) + " of " + clock(status.duration));
    }
    dur.textContent = clock(status.duration);

    const playing = !status.paused;
    playPause.setAttribute("aria-label", playing ? "Pause" : "Play");
    playPause.setAttribute("aria-pressed", playing ? "true" : "false");
    playPause.querySelector('[data-icon="play"]').classList.toggle("is-active", !playing);
    playPause.querySelector('[data-icon="pause"]').classList.toggle("is-active", playing);

    volRead.textContent = Math.round(status.volume) + "%";
    volumeBlock.style.setProperty("--vol", Math.max(0, Math.min(100, status.volume)) + "%");
    volumeBlock.classList.toggle("is-muted", !!status.muted);
    $("volCaption").textContent = status.muted ? "Muted" : "Volume";
    muteBtn.setAttribute("aria-label", status.muted ? "Unmute" : "Mute");
    muteBtn.setAttribute("aria-pressed", status.muted ? "true" : "false");
    muteBtn.querySelector('[data-vol-icon="on"]').classList.toggle("is-hidden", !!status.muted);
    muteBtn.querySelector('[data-vol-icon="off"]').classList.toggle("is-hidden", !status.muted);

    const exact = SPEED_OPTS.findIndex((v) => Math.abs(v - (status.speed || 1)) < 0.001);
    speeds.classList.toggle("has-selection", exact >= 0);
    if (exact >= 0) document.documentElement.style.setProperty("--speed-i", String(exact));
    speeds.querySelectorAll("[data-speed]").forEach((b) => {
      const on = exact >= 0 && Number(b.dataset.speed) === SPEED_OPTS[exact];
      b.setAttribute("aria-checked", on ? "true" : "false");
    });

    $("audioDelayRead").textContent = formatDelay(status.audioDelay);
    $("subDelayRead").textContent = formatDelay(status.subDelay);

    const audioSel = (status.audioTracks || []).find((t) => t.selected);
    const subSel = (status.subtitleTracks || []).find((t) => t.selected);
    $("audioActive").textContent = audioSel ? (audioSel.title || ("Track " + audioSel.id)) : "";
    $("subActive").textContent = subSel ? (subSel.title || ("Track " + subSel.id)) : "";
    $("audioCount").textContent = String((status.audioTracks || []).length);
    $("subCount").textContent = String((status.subtitleTracks || []).length);

    const subsOff = !(status.subtitleTracks || []).some((t) => t.selected);
    $("subOff").setAttribute("aria-pressed", subsOff ? "true" : "false");
    $("subOff").classList.toggle("is-pressed", subsOff);

    remote.classList.toggle("is-idle", !!status.idle);

    lastAudioKey = renderTracks(audioTracksEl, status.audioTracks, "audio", lastAudioKey);
    lastSubKey = renderTracks(subTracksEl, status.subtitleTracks, "subtitle", lastSubKey);
  }

  function send(obj) {
    if (ws && ws.readyState === 1) ws.send(JSON.stringify(obj));
  }

  function connect() {
    if (!token) { showPair("Enter the pairing token from the Mac."); return; }
    localStorage.setItem("cinemalinkToken", token);
    pair.classList.remove("is-visible");
    remote.classList.add("is-visible");
    $("pairSpinner").hidden = false;
    $("pairBtn").disabled = true;
    setConn("Connecting…", "connecting");

    const proto = location.protocol === "https:" ? "wss:" : "ws:";
    const url = proto + "//" + location.host + "/ws?token=" + encodeURIComponent(token);
    if (ws) try { ws.close(); } catch (_) {}
    ws = new WebSocket(url);
    ws.onopen = () => {
      $("pairSpinner").hidden = true;
      $("pairBtn").disabled = false;
      setConn("Connected", "connected");
    };
    ws.onclose = () => {
      $("pairSpinner").hidden = true;
      $("pairBtn").disabled = false;
      setConn("Disconnected", "disconnected", "Reconnect from Play, or re-pair.");
    };
    ws.onerror = () => {
      $("pairSpinner").hidden = true;
      $("pairBtn").disabled = false;
      setConn("Disconnected", "disconnected", "Check Wi‑Fi and the pairing token.");
    };
    ws.onmessage = (ev) => {
      try {
        const msg = JSON.parse(ev.data);
        if (msg.type === "status") { status = Object.assign(status, msg); render(); }
        else if (msg.type === "error") setConn("Connected", "connected", msg.message || "Error");
      } catch (_) {}
    };
  }

  function showPair(msg) {
    remote.classList.remove("is-visible");
    pair.classList.add("is-visible");
    tokenInput.value = token;
    setAlert(pairAlert, pairStatus, msg || "");
  }

  $("pairBtn").onclick = () => {
    token = tokenInput.value.trim();
    if (!token) { setAlert(pairAlert, pairStatus, "Token required."); return; }
    setAlert(pairAlert, pairStatus, "");
    connect();
  };
  tokenInput.addEventListener("keydown", (e) => {
    if (e.key === "Enter") $("pairBtn").click();
  });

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

  bindDisclosure("audioDisclosure", "audioDisclosureBtn");
  bindDisclosure("subDisclosure", "subDisclosureBtn");
  syncDisclosureDefaults();
  window.addEventListener("resize", syncDisclosureDefaults);

  scrub.addEventListener("pointerdown", () => {
    scrubbing = true;
    scrubHit.classList.add("is-dragging");
  });
  const commitScrub = () => {
    scrubbing = false;
    scrubHit.classList.remove("is-dragging");
    if (status.duration > 0) {
      send({ op: "seek", position: (Number(scrub.value) / 1000) * status.duration });
    }
  };
  scrub.addEventListener("pointerup", commitScrub);
  scrub.addEventListener("change", commitScrub);
  scrub.addEventListener("input", () => {
    // Preview only while dragging — do not seek on every input tick.
    const pct = (Number(scrub.value) / 1000) * 100;
    scrub.style.setProperty("--progress", pct + "%");
    document.documentElement.style.setProperty("--progress", pct + "%");
    if (status.duration > 0) pos.textContent = clock((Number(scrub.value) / 1000) * status.duration);
  });

  if (token) connect(); else showPair();
})();
</script>
</body>
</html>
"""#
}
