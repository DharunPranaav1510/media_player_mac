import Foundation

enum CinemaLinkRemoteAssets {
    static let tokensCSS: String = #"""
/* CinemaLink design tokens — Quiet instrument (light only) */
:root {
  color-scheme: light;

  --bg: #F3F2EE;
  --surface: #FFFFFF;
  --surface-sunken: #EAE8E2;
  --line: rgba(21, 23, 26, 0.08);
  --line-strong: rgba(21, 23, 26, 0.14);
  --text: #15171A;
  --text-2: #4A4F57;
  --text-3: #666B73;
  --accent: #F04A12;
  --accent-tint: #FDEBE3;
  --success: #1E8E4E;
  --warning: #B7791F;
  --danger: #C0352B;
  --danger-tint: #FDECEA;

  --font: -apple-system, BlinkMacSystemFont, "SF Pro Text", system-ui, sans-serif;
  --font-mono: ui-monospace, "SF Mono", Menlo, Consolas, monospace;

  --r-sm: 10px;
  --r-md: 14px;
  --r-lg: 20px;
  --r-xl: 28px;
  --r-full: 999px;

  --shadow:
    0 1px 2px rgba(21, 23, 26, 0.04),
    0 6px 20px rgba(21, 23, 26, 0.05);

  --ease: cubic-bezier(0.2, 0.8, 0.2, 1);
  --dur-press: 120ms;
  --dur-state: 200ms;

  --tap: 44px;
  --tap-lg: 56px;
  --play: 76px;

  --space-1: 4px;
  --space-2: 8px;
  --space-3: 12px;
  --space-4: 16px;
  --space-5: 20px;
  --space-6: 24px;
  --space-8: 32px;
  --space-10: 40px;

  --progress: 0%;
  --speed-i: 0;
  --speed-n: 5;
}
"""#

    static let baseCSS: String = #"""
*,
*::before,
*::after {
  box-sizing: border-box;
}

html {
  -webkit-text-size-adjust: 100%;
  text-size-adjust: 100%;
}

body {
  margin: 0;
  min-height: 100dvh;
  font-family: var(--font);
  font-size: 17px;
  line-height: 22px;
  color: var(--text);
  background: var(--bg);
  overscroll-behavior-y: none;
  -webkit-tap-highlight-color: transparent;
}

button,
input {
  font: inherit;
  color: inherit;
}

button {
  appearance: none;
  border: 0;
  background: none;
  margin: 0;
  padding: 0;
  cursor: pointer;
  touch-action: manipulation;
  user-select: none;
  -webkit-user-select: none;
  -webkit-touch-callout: none;
}

button:disabled {
  cursor: default;
}

input {
  margin: 0;
}

svg {
  display: block;
  flex-shrink: 0;
}

.tabular {
  font-variant-numeric: tabular-nums;
}

.app-root {
  container-type: inline-size;
  container-name: app;
  min-height: 100dvh;
  padding:
    max(16px, env(safe-area-inset-top))
    max(16px, env(safe-area-inset-right))
    max(16px, env(safe-area-inset-bottom))
    max(16px, env(safe-area-inset-left));
}

.pair-root {
  min-height: 100dvh;
  background: var(--bg);
  padding:
    max(40px, env(safe-area-inset-top))
    max(16px, env(safe-area-inset-right))
    max(16px, env(safe-area-inset-bottom))
    max(16px, env(safe-area-inset-left));
  display: none;
}

.pair-root.is-visible {
  display: block;
}

.remote-root {
  display: none;
}

.remote-root.is-visible {
  display: block;
}

.remote-layout {
  display: flex;
  flex-direction: column;
  gap: 12px;
  width: min(100%, 720px);
  margin: 0 auto;
}

.surface {
  background: var(--surface);
  border: 1px solid var(--line);
  border-radius: var(--r-xl);
  box-shadow: var(--shadow);
}

.surface--player,
.surface--controls,
.surface--tracks {
  padding: 20px;
}

.header {
  position: sticky;
  top: 0;
  z-index: 20;
  height: calc(52px + env(safe-area-inset-top));
  padding-top: env(safe-area-inset-top);
  margin:
    calc(-1 * max(16px, env(safe-area-inset-top)))
    calc(-1 * max(16px, env(safe-area-inset-right)))
    0
    calc(-1 * max(16px, env(safe-area-inset-left)));
  padding-left: max(16px, env(safe-area-inset-left));
  padding-right: max(16px, env(safe-area-inset-right));
  background: var(--bg);
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
}

.header__brand {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  font-size: 17px;
  font-weight: 600;
  letter-spacing: -0.01em;
  color: var(--text);
}

.header__brand svg {
  width: 20px;
  height: 20px;
}

.footer {
  padding: 0 4px 8px;
}

.footer__hint {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 6px;
  margin: 24px 0 0;
  color: var(--text-3);
  font-size: 12px;
  font-weight: 500;
  line-height: 16px;
  text-align: center;
}

.footer__hint svg {
  width: 14px;
  height: 14px;
}

.remote-root.is-inert .surface--player,
.remote-root.is-inert .surface--controls,
.remote-root.is-inert .surface--tracks {
  opacity: 0.55;
  pointer-events: none;
}

.remote-root.is-idle .timeline,
.remote-root.is-idle .transport,
.remote-root.is-idle .skip-row {
  opacity: 0.4;
  pointer-events: none;
}

@container app (min-width: 600px) {
  .remote-layout {
    gap: 16px;
  }

  .surface--player,
  .surface--controls,
  .surface--tracks {
    padding: 24px;
  }

  .tracks-grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 16px;
  }
}

@container app (min-width: 1024px) {
  .remote-layout {
    width: 100%;
    max-width: none;
    display: grid;
    grid-template-columns: minmax(0, 52%) minmax(0, 48%);
    grid-template-rows: auto minmax(0, 1fr) auto;
    gap: 20px 24px;
    min-height: calc(100dvh - max(16px, env(safe-area-inset-top)) - max(16px, env(safe-area-inset-bottom)));
  }

  .header {
    grid-column: 1 / -1;
  }

  .pane-left {
    display: flex;
    flex-direction: column;
    justify-content: center;
    min-height: 0;
  }

  .pane-right {
    display: flex;
    flex-direction: column;
    gap: 16px;
    min-height: 0;
    max-height: 100%;
    overflow-y: auto;
    overscroll-behavior: contain;
    scrollbar-width: none;
  }

  .pane-right::-webkit-scrollbar {
    width: 0;
    height: 0;
  }

  .tracks-grid {
    display: flex;
    flex-direction: column;
    gap: 16px;
  }

  /* Wide: track lists expanded by default via [data-layout=wide] on root */
  .footer {
    grid-column: 1 / -1;
  }
}

/* iPhone landscape: split now/timeline vs transport/skip inside player card */
@media (orientation: landscape) and (max-height: 500px) {
  .header {
    height: calc(40px + env(safe-area-inset-top));
  }

  .surface--player {
    display: grid;
    grid-template-columns: 1fr 1fr;
    grid-template-areas:
      "now acts"
      "time acts";
    gap: 12px 16px;
    align-items: center;
  }

  .now {
    grid-area: now;
  }

  .timeline {
    grid-area: time;
    margin-top: 0;
  }

  .player-actions {
    grid-area: acts;
    margin-top: 0;
    display: flex;
    flex-direction: column;
    gap: 12px;
  }

  .transport {
    margin-top: 0;
    max-width: none;
  }
}

@media (prefers-reduced-motion: reduce) {
  .status-pill__dot.is-pulse {
    animation: none;
  }

  .seg__pill,
  .icon-layer,
  .disclosure__panel,
  .disclosure__chevron {
    transition: none;
  }

  .btn:active,
  .icon-btn:active,
  .seg__btn:active,
  .track-row:active,
  .skip-btn:active {
    transform: none;
  }
}
"""#

    static let componentsCSS: String = #"""
/* ——— Primitives ——— */

.btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
  min-height: var(--tap);
  padding: 0 16px;
  border-radius: var(--r-md);
  border: 1px solid transparent;
  font-size: 15px;
  font-weight: 600;
  line-height: 20px;
  transition:
    transform var(--dur-press) var(--ease),
    background-color var(--dur-state) var(--ease),
    border-color var(--dur-state) var(--ease),
    color var(--dur-state) var(--ease);
}

.btn:active {
  transform: scale(0.97);
}

.btn--filled {
  background: var(--text);
  color: #fff;
}

.btn--outlined {
  background: var(--surface);
  border-color: var(--line-strong);
  color: var(--text);
}

.btn--ghost {
  background: transparent;
  color: var(--text);
}

.btn--danger {
  background: var(--danger-tint);
  color: var(--danger);
}

.btn--block {
  width: 100%;
  min-height: 52px;
  font-size: 17px;
  line-height: 22px;
}

.btn svg {
  width: 20px;
  height: 20px;
}

.btn.is-pressed,
.btn[aria-pressed="true"] {
  background: var(--accent-tint);
  border-color: rgba(240, 74, 18, 0.28);
  color: var(--text);
}

.btn:focus-visible,
.icon-btn:focus-visible,
.seg__btn:focus-visible,
.skip-btn:focus-visible,
.track-row:focus-visible,
.field:focus-visible,
.disclosure__toggle:focus-visible {
  outline: 2px solid var(--text);
  outline-offset: 2px;
}

@media (hover: hover) {
  .btn--outlined:hover {
    background: var(--surface-sunken);
  }

  .btn--ghost:hover,
  .icon-btn--ghost:hover {
    background: var(--surface-sunken);
  }

  .track-row:hover {
    background: var(--surface-sunken);
  }
}

.icon-btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 48px;
  height: 48px;
  border-radius: var(--r-md);
  border: 1px solid transparent;
  color: var(--text);
  transition:
    transform var(--dur-press) var(--ease),
    background-color var(--dur-state) var(--ease),
    border-color var(--dur-state) var(--ease);
}

.icon-btn:active {
  transform: scale(0.97);
}

.icon-btn--outlined {
  border-color: var(--line-strong);
  background: var(--surface);
}

.icon-btn--ghost {
  background: transparent;
}

.icon-btn--sunken {
  width: var(--tap-lg);
  height: var(--tap-lg);
  border-radius: var(--r-full);
  background: var(--surface-sunken);
}

.icon-btn svg {
  width: 24px;
  height: 24px;
}

.icon-btn--sunken svg {
  width: 28px;
  height: 28px;
}

.icon-btn--ghost svg {
  width: 26px;
  height: 26px;
}

.chip {
  display: inline-flex;
  align-items: center;
  height: 24px;
  padding: 0 10px;
  border-radius: var(--r-full);
  background: var(--surface-sunken);
  color: var(--text-2);
  font-size: 12px;
  font-weight: 500;
  line-height: 16px;
  max-width: 100%;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.chip--emphasis {
  color: var(--text);
}

.status-pill {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  height: 28px;
  padding: 0 12px;
  border-radius: var(--r-full);
  background: var(--surface);
  border: 1px solid var(--line);
  color: var(--text-2);
  font-size: 13px;
  font-weight: 500;
  line-height: 18px;
}

.status-pill__dot {
  width: 8px;
  height: 8px;
  border-radius: var(--r-full);
  background: var(--text-3);
}

.status-pill.is-connected .status-pill__dot {
  background: var(--success);
}

.status-pill.is-connecting .status-pill__dot {
  background: var(--warning);
}

.status-pill.is-disconnected .status-pill__dot {
  background: var(--danger);
}

.status-pill__dot.is-pulse {
  animation: statusPulse 1.2s var(--ease) infinite;
}

@keyframes statusPulse {
  0%, 100% { opacity: 0.45; }
  50% { opacity: 1; }
}

.inline-alert {
  display: grid;
  grid-template-rows: 0fr;
  transition: grid-template-rows var(--dur-state) var(--ease);
}

.inline-alert.is-visible {
  grid-template-rows: 1fr;
  margin-top: 12px;
}

.inline-alert__inner {
  overflow: hidden;
  min-height: 0;
}

.inline-alert__body {
  display: flex;
  align-items: flex-start;
  gap: 8px;
  padding: 10px 12px;
  border-radius: var(--r-md);
  background: var(--danger-tint);
  color: var(--danger);
  font-size: 14px;
  font-weight: 500;
  line-height: 20px;
}

.inline-alert__body svg {
  width: 16px;
  height: 16px;
  margin-top: 2px;
}

.field {
  width: 100%;
  height: 52px;
  padding: 0 16px;
  border-radius: var(--r-md);
  border: 1px solid var(--line-strong);
  background: var(--surface);
  font-family: var(--font-mono);
  font-size: 16px;
  line-height: 22px;
  outline: none;
  transition: border-color var(--dur-state) var(--ease), box-shadow var(--dur-state) var(--ease);
}

.field:focus {
  border-color: var(--text);
  box-shadow: 0 0 0 3px rgba(21, 23, 26, 0.12);
}

.label {
  display: block;
  margin-bottom: 8px;
  font-size: 13px;
  font-weight: 600;
  line-height: 18px;
  color: var(--text-2);
}

.section-label {
  font-size: 13px;
  font-weight: 600;
  line-height: 18px;
  color: var(--text-2);
  margin: 0 0 12px;
}

.spinner {
  width: 16px;
  height: 16px;
  border: 2px solid rgba(255, 255, 255, 0.35);
  border-top-color: #fff;
  border-radius: var(--r-full);
  animation: spin 0.7s linear infinite;
}

@keyframes spin {
  to { transform: rotate(360deg); }
}

/* ——— Pairing ——— */

.pair-card {
  width: min(100%, 400px);
  margin: 0 auto;
  padding: 28px;
  background: var(--surface);
  border: 1px solid var(--line);
  border-radius: var(--r-xl);
  box-shadow: var(--shadow);
}

.pair-card__brand {
  display: flex;
  align-items: center;
  gap: 10px;
  margin-bottom: 12px;
  font-size: 28px;
  font-weight: 600;
  line-height: 32px;
  letter-spacing: -0.02em;
}

.pair-card__brand svg {
  width: 28px;
  height: 28px;
}

.pair-card__lede {
  margin: 0 0 24px;
  max-width: 32ch;
  color: var(--text-2);
  font-size: 15px;
  line-height: 22px;
}

.pair-card__actions {
  margin-top: 16px;
}

/* ——— Player ——— */

.now__title {
  margin: 0;
  font-size: 26px;
  font-weight: 600;
  line-height: 30px;
  letter-spacing: -0.02em;
  display: -webkit-box;
  -webkit-box-orient: vertical;
  -webkit-line-clamp: 2;
  overflow: hidden;
  text-wrap: balance;
}

.now__title.is-empty {
  color: var(--text-3);
}

.now__meta {
  margin: 8px 0 0;
  color: var(--text-2);
  font-size: 15px;
  line-height: 20px;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.now__meta.is-hidden {
  display: none;
}

.now__chips {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-top: 12px;
}

.now__chips:empty {
  display: none;
}

.timeline {
  margin-top: 20px;
}

.timeline__hit {
  touch-action: none;
  height: var(--tap);
  display: flex;
  align-items: center;
}

.timeline__range {
  -webkit-appearance: none;
  appearance: none;
  width: 100%;
  height: var(--tap);
  background: transparent;
  margin: 0;
  --progress: 0%;
}

.timeline__range::-webkit-slider-runnable-track {
  height: 6px;
  border-radius: var(--r-full);
  background: linear-gradient(
    90deg,
    var(--accent) 0 var(--progress),
    var(--surface-sunken) var(--progress) 100%
  );
}

.timeline__range::-webkit-slider-thumb {
  -webkit-appearance: none;
  appearance: none;
  width: 18px;
  height: 18px;
  margin-top: -6px;
  border-radius: var(--r-full);
  background: var(--text);
  border: 0;
  transition: width var(--dur-press) var(--ease), height var(--dur-press) var(--ease), margin-top var(--dur-press) var(--ease);
}

.timeline__hit.is-dragging .timeline__range::-webkit-slider-thumb {
  width: 24px;
  height: 24px;
  margin-top: -9px;
}

.timeline__times {
  display: flex;
  justify-content: space-between;
  margin-top: 4px;
  color: var(--text-2);
  font-size: 13px;
  font-weight: 500;
  line-height: 18px;
}

.player-actions {
  margin-top: 16px;
}

.transport {
  display: flex;
  align-items: center;
  justify-content: space-between;
  max-width: 380px;
  margin: 0 auto;
}

.play-btn {
  position: relative;
  width: var(--play);
  height: var(--play);
  border-radius: var(--r-full);
  background: var(--text);
  color: #fff;
  transition: transform var(--dur-press) var(--ease);
}

.play-btn:active {
  transform: scale(0.97);
}

.play-btn svg {
  width: 32px;
  height: 32px;
}

.icon-layer {
  position: absolute;
  inset: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  opacity: 0;
  transform: scale(0.9);
  transition: opacity var(--dur-press) var(--ease), transform var(--dur-press) var(--ease);
  pointer-events: none;
}

.icon-layer.is-active {
  opacity: 1;
  transform: scale(1);
}

.skip-row {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 8px;
  margin-top: 16px;
}

.skip-btn {
  height: var(--tap);
  border-radius: var(--r-md);
  border: 1px solid var(--line-strong);
  background: var(--surface);
  color: var(--text);
  font-size: 15px;
  font-weight: 600;
  line-height: 20px;
  font-variant-numeric: tabular-nums;
  transition: transform var(--dur-press) var(--ease), background-color var(--dur-state) var(--ease);
}

.skip-btn:active {
  transform: scale(0.97);
  background: var(--surface-sunken);
}

/* ——— Controls ——— */

.controls-block + .controls-block {
  margin-top: 16px;
  padding-top: 16px;
  border-top: 1px solid var(--line);
}

.volume {
  display: grid;
  grid-template-columns: 48px 48px minmax(0, 1fr) 48px;
  gap: 12px;
  align-items: center;
}

.volume__readout {
  text-align: center;
  min-width: 0;
}

.volume__caption {
  margin: 0 0 4px;
  font-size: 12px;
  font-weight: 500;
  line-height: 16px;
  color: var(--text-3);
}

.volume__value {
  margin: 0;
  font-size: 28px;
  font-weight: 600;
  line-height: 32px;
  font-variant-numeric: tabular-nums;
  color: var(--text);
}

.volume.is-muted .volume__value,
.volume.is-muted .volume__caption {
  color: var(--text-3);
}

.volume__bar {
  margin: 8px auto 0;
  width: 64px;
  height: 4px;
  border-radius: var(--r-full);
  background: var(--surface-sunken);
  overflow: hidden;
}

.volume__bar > span {
  display: block;
  height: 100%;
  width: var(--vol, 0%);
  background: var(--text);
  border-radius: var(--r-full);
}

.volume.is-muted .volume__bar > span {
  background: var(--text-3);
}

.seg {
  position: relative;
  display: grid;
  grid-template-columns: repeat(5, minmax(0, 1fr));
  height: var(--tap);
  padding: 3px;
  border-radius: var(--r-md);
  background: var(--surface-sunken);
}

.seg__pill {
  position: absolute;
  top: 3px;
  bottom: 3px;
  left: 3px;
  width: calc((100% - 6px) / 5);
  border-radius: var(--r-sm);
  background: var(--text);
  transform: translateX(calc(var(--speed-i) * 100%));
  transition: transform var(--dur-state) var(--ease), opacity var(--dur-state) var(--ease);
  opacity: 0;
  pointer-events: none;
}

.seg.has-selection .seg__pill {
  opacity: 1;
}

.seg__btn {
  position: relative;
  z-index: 1;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: var(--r-sm);
  font-size: 15px;
  font-weight: 600;
  line-height: 20px;
  font-variant-numeric: tabular-nums;
  color: var(--text-2);
  transition: color var(--dur-state) var(--ease);
}

.seg__btn[aria-checked="true"] {
  color: #fff;
}

.actions-row {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 12px;
}

.actions-row .btn {
  height: 50px;
  width: 100%;
}

.actions-row .btn svg {
  width: 20px;
  height: 20px;
}

/* ——— Track sections ——— */

.track-section__head {
  display: flex;
  align-items: flex-start;
  gap: 10px;
}

.track-section__head svg {
  width: 20px;
  height: 20px;
  margin-top: 2px;
  color: var(--text);
}

.track-section__title {
  margin: 0;
  font-size: 17px;
  font-weight: 600;
  line-height: 22px;
}

.track-section__active {
  margin: 2px 0 0;
  font-size: 13px;
  line-height: 18px;
  color: var(--text-2);
}

.track-section__active:empty {
  display: none;
}

.track-actions {
  display: flex;
  flex-wrap: wrap;
  align-items: flex-end;
  justify-content: space-between;
  gap: 12px;
  margin-top: 16px;
}

.track-actions__left {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  align-items: center;
}

.track-actions__left .btn {
  width: auto;
  flex: 0 0 auto;
}

.stepper {
  display: grid;
  grid-template-columns: 44px 64px 44px;
  gap: 8px;
  align-items: end;
}

.stepper__meta {
  text-align: center;
}

.stepper__caption {
  display: block;
  margin-bottom: 4px;
  font-size: 12px;
  font-weight: 500;
  line-height: 16px;
  color: var(--text-3);
}

.stepper__value {
  display: block;
  font-size: 17px;
  font-weight: 600;
  line-height: 22px;
  font-variant-numeric: tabular-nums;
  color: var(--text);
}

.disclosure {
  margin-top: 16px;
}

.disclosure__toggle {
  width: 100%;
  min-height: var(--tap);
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  padding: 0 4px;
  color: var(--text);
  font-size: 15px;
  font-weight: 600;
  line-height: 20px;
  border-radius: var(--r-sm);
}

.disclosure__badge {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  min-width: 24px;
  height: 24px;
  padding: 0 8px;
  margin-left: 8px;
  border-radius: var(--r-full);
  background: var(--surface-sunken);
  color: var(--text-2);
  font-size: 12px;
  font-weight: 600;
  font-variant-numeric: tabular-nums;
}

.disclosure__chevron {
  width: 20px;
  height: 20px;
  color: var(--text-3);
  transition: transform var(--dur-state) var(--ease);
}

.disclosure.is-open .disclosure__chevron {
  transform: rotate(180deg);
}

.disclosure__panel {
  display: grid;
  grid-template-rows: 0fr;
  transition: grid-template-rows var(--dur-state) var(--ease);
}

.disclosure.is-open .disclosure__panel {
  grid-template-rows: 1fr;
}

.disclosure__panel-inner {
  overflow: hidden;
  min-height: 0;
}

.track-list {
  margin-top: 8px;
}

.track-row {
  width: 100%;
  min-height: 52px;
  padding: 10px 16px;
  border-radius: var(--r-sm);
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  text-align: left;
  transition: background-color var(--dur-state) var(--ease), transform var(--dur-press) var(--ease);
}

.track-row + .track-row {
  box-shadow: inset 0 1px 0 var(--line);
}

.track-row:active {
  background: var(--surface-sunken);
  transform: scale(0.97);
}

.track-row.is-selected {
  background: var(--accent-tint);
  box-shadow: none;
}

.track-row__label {
  font-size: 16px;
  font-weight: 500;
  line-height: 22px;
  display: -webkit-box;
  -webkit-box-orient: vertical;
  -webkit-line-clamp: 2;
  overflow: hidden;
}

.track-row__check {
  width: 22px;
  height: 22px;
  border-radius: var(--r-full);
  background: var(--accent);
  color: #fff;
  display: none;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
}

.track-row.is-selected .track-row__check {
  display: inline-flex;
}

.track-row__check svg {
  width: 14px;
  height: 14px;
}

.track-empty {
  margin: 8px 0 0;
  color: var(--text-3);
  font-size: 15px;
  line-height: 20px;
}
"""#

    static let webManifest: String = #"""
{
  "name": "CinemaLink",
  "short_name": "CinemaLink",
  "display": "standalone",
  "start_url": "/",
  "background_color": "#F3F2EE",
  "theme_color": "#F3F2EE",
  "icons": [
    {
      "src": "/apple-touch-icon.png",
      "sizes": "180x180",
      "type": "image/png"
    }
  ]
}
"""#

    static let appleTouchIconPNGBase64 = "iVBORw0KGgoAAAANSUhEUgAAALQAAAC0CAIAAACyr5FlAAACm0lEQVR42u3cQU7DMBCGUV8CIXH/87GAC3TBFlWCxuOZP0/6lGUb4lcTtXbW99en9GvLJRAcgkNwCA7BITgEh+AQHIJDgkNwCA7BITgEh+D4Y2/vH/rp1jgM/wgxiwlKDuMwohOJLCwQOYPD4I32sbBApBSHocrwscjgowiH4UnyscjgYzsOQ5LnAw44NuMwGJE+Fhl8wAFHOQ4DEOwDDjj24HDps33AAQcccFTicNHjfcABBxxwwCE4BIfgUBQOl/sOPuCAAw444BAcgkNwCA7BITgEBxxwwAEHHHDAITgEh+AQHIJDcAgOOOCAAw444IBDcAgOwbHzAjV8KUTOm3jl2O2N8EpQ9W8QB98awXv5ewLi+AngeFOIT3y0OhlMGZ105BVWcKmtJXvkk1D/t1DYTuH0749oS6P2Crg+58/ZAGRl/+PGUePsyrEpu5EibLaw5rzY6mir4dR1k2mMs5MT2B0mM8III4wwwggjjLDuN/t3uPE3n5nPCCOMMMIII4wwwnzL71t+v1T6pZIt6ywIs2LMijErYK2A5cy6fuv67WWyl4lC+0DtA7Xb3tFuew8x8RATTMdh7XYCOHoYnofhIehxn3h10NbtpRARHIIDDjjggAMOOOAQHIJDcAgOwSE4BIfLDQcccMABBxxwwCE4BIfgEByCQ3AIDjjggAMOOODYh4OPeBlwwAEHHHAIDsEhOBSIg49sGXDAAQcc9Tj4CJYBBxw7cfCRKgMOODbj4CNSxmU4+MiTAQccJTj4CJNxMQ4+kmRcj4OPGBlbcPCRIWMXDj4CZGzEgchoFhU4+JgrowIHIhNZlOJAZBaLAzgoGWHiMA5iujnojkPdgkNwCA7BITgEh+AQHIJDcAgOCQ7BITgEh+BQrx44e5Ps5UBqyQAAAABJRU5ErkJggg=="

    static var appleTouchIconPNG: Data { Data(base64Encoded: appleTouchIconPNGBase64) ?? Data() }
}
