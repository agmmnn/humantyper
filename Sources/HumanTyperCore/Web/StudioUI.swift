import Foundation

/// Embedded zero-dependency Web & Mobile PWA Studio (Type / Calibrate / Profiles).
public enum StudioUI {
    public static let manifestJSON = """
    {
      "name": "HumanTyper Studio",
      "short_name": "HumanTyper",
      "start_url": "/",
      "display": "standalone",
      "background_color": "#090c10",
      "theme_color": "#090c10",
      "icons": [
        {
          "src": "/icon.png",
          "sizes": "192x192",
          "type": "image/png",
          "purpose": "any maskable"
        }
      ]
    }
    """

    public static let iconSVG = """
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">
      <defs>
        <linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0%" stop-color="#3b82f6"/>
          <stop offset="100%" stop-color="#10b981"/>
        </linearGradient>
      </defs>
      <rect width="128" height="128" rx="28" fill="#11161f"/>
      <rect x="18" y="36" width="92" height="56" rx="12" fill="none" stroke="url(#g)" stroke-width="6"/>
      <rect x="30" y="49" width="11" height="11" rx="2.5" fill="#e6edf3"/>
      <rect x="47" y="49" width="11" height="11" rx="2.5" fill="#e6edf3"/>
      <rect x="64" y="49" width="11" height="11" rx="2.5" fill="#e6edf3"/>
      <rect x="81" y="49" width="17" height="11" rx="2.5" fill="#3b82f6"/>
      <rect x="36" y="68" width="56" height="10" rx="3" fill="#e6edf3"/>
    </svg>
    """

    public static let html = """
    <!doctype html>
    <html lang="en">
    <head>
      <meta charset="utf-8" />
      <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, viewport-fit=cover" />
      <meta name="apple-mobile-web-app-capable" content="yes" />
      <meta name="apple-mobile-web-app-status-bar-style" content="black-translucent" />
      <meta name="apple-mobile-web-app-title" content="HumanTyper" />
      <meta name="theme-color" content="#090c10" />
      <link rel="manifest" href="/manifest.json" />
      <link rel="icon" href="/icon.png" type="image/png" />
      <link rel="apple-touch-icon" href="/icon.png" />
      <title>HumanTyper Studio</title>
      <style>
        :root {
          --bg: #090c10;
          --surface: #11161f;
          --surface-2: #171e2b;
          --border: rgba(255, 255, 255, 0.09);
          --border-strong: rgba(255, 255, 255, 0.16);
          --text: #eef2f8;
          --muted: #8b95a7;
          --dim: #556070;
          --accent: #3b82f6;
          --accent-soft: rgba(59, 130, 246, 0.16);
          --ok: #10b981;
          --warn: #f59e0b;
          --danger: #ef4444;
          --radius: 14px;
        }
        * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }
        body {
          margin: 0;
          padding: max(14px, env(safe-area-inset-top)) 16px max(28px, env(safe-area-inset-bottom));
          background: radial-gradient(900px 420px at 50% -10%, rgba(59, 130, 246, 0.12), transparent 65%), var(--bg);
          color: var(--text);
          font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "Inter", system-ui, sans-serif;
          -webkit-font-smoothing: antialiased;
          max-width: 720px;
          margin-inline: auto;
        }
        header {
          display: flex;
          align-items: center;
          justify-content: space-between;
          gap: 12px;
          padding: 8px 0 14px;
        }
        .brand {
          display: flex;
          align-items: center;
          gap: 10px;
        }
        .brand img { width: 32px; height: 32px; border-radius: 8px; }
        .brand h1 { font-size: 18px; margin: 0; font-weight: 650; letter-spacing: -0.02em; }
        .brand span { font-size: 11px; color: var(--muted); display: block; margin-top: 1px; }
        .badges { display: flex; align-items: center; gap: 6px; flex-wrap: wrap; justify-content: flex-end; }
        .pill {
          font-size: 12px;
          font-weight: 500;
          padding: 5px 10px;
          border-radius: 999px;
          background: var(--surface);
          border: 1px solid var(--border);
          color: var(--muted);
          display: inline-flex;
          align-items: center;
          gap: 6px;
        }
        .pill .dot { width: 7px; height: 7px; border-radius: 50%; background: var(--dim); }
        .pill.ok { border-color: rgba(16, 185, 129, 0.45); color: #6ee7b7; }
        .pill.ok .dot { background: var(--ok); }
        .pill.active { border-color: rgba(59, 130, 246, 0.55); color: #93c5fd; }
        .pill.active .dot { background: var(--accent); box-shadow: 0 0 8px var(--accent); }
        .pill.warn { border-color: rgba(245, 158, 11, 0.5); color: #fcd34d; }
        .pill.warn .dot { background: var(--warn); }
        .pill.err { border-color: rgba(239, 68, 68, 0.5); color: #fca5a5; }
        .pill.err .dot { background: var(--danger); }

        .tabs {
          display: grid;
          grid-template-columns: repeat(3, 1fr);
          gap: 6px;
          background: var(--surface);
          border: 1px solid var(--border);
          padding: 4px;
          border-radius: 12px;
          margin-bottom: 14px;
        }
        .tab-btn {
          background: transparent;
          border: 0;
          color: var(--muted);
          font-size: 13.5px;
          font-weight: 600;
          padding: 9px 10px;
          border-radius: 9px;
          cursor: pointer;
          transition: background 0.15s, color 0.15s;
        }
        .tab-btn.active {
          background: var(--surface-2);
          color: var(--text);
          box-shadow: inset 0 0 0 1px var(--border-strong);
        }

        .panel { display: none; }
        .panel.active { display: block; }

        .card {
          background: var(--surface);
          border: 1px solid var(--border);
          border-radius: var(--radius);
          padding: 15px;
          margin-bottom: 12px;
        }
        .card-head {
          display: flex;
          align-items: center;
          justify-content: space-between;
          gap: 8px;
          margin-bottom: 10px;
        }
        .card-title { font-size: 13px; font-weight: 600; color: var(--muted); text-transform: uppercase; letter-spacing: 0.04em; }

        .banner {
          display: none;
          background: rgba(245, 158, 11, 0.1);
          border: 1px solid rgba(245, 158, 11, 0.35);
          color: #fde68a;
          border-radius: 12px;
          padding: 11px 14px;
          font-size: 13px;
          line-height: 1.45;
          margin-bottom: 12px;
        }

        .presets { display: flex; flex-wrap: wrap; gap: 6px; margin-bottom: 10px; }
        .chip {
          background: var(--bg);
          border: 1px solid var(--border);
          color: var(--text);
          padding: 6px 10px;
          font-size: 12px;
          font-weight: 500;
          border-radius: 8px;
          cursor: pointer;
        }
        .chip:hover, .chip.active { border-color: var(--accent); color: #93c5fd; }

        textarea, input[type="text"], select {
          width: 100%;
          background: var(--bg);
          color: var(--text);
          border: 1px solid var(--border);
          border-radius: 10px;
          padding: 11px 12px;
          font-size: 15px;
          outline: none;
          font-family: inherit;
        }
        textarea {
          min-height: 145px;
          line-height: 1.5;
          resize: vertical;
          font-family: ui-monospace, "SF Mono", Menlo, monospace;
          font-size: 13.5px;
        }
        textarea:focus, input[type="text"]:focus, select:focus { border-color: var(--accent); }

        .actions {
          display: grid;
          grid-template-columns: 1fr auto auto auto;
          gap: 8px;
          margin-top: 12px;
        }
        @media (max-width: 500px) {
          .actions { grid-template-columns: 1fr 1fr; }
        }
        .btn {
          border: 1px solid transparent;
          border-radius: 11px;
          padding: 12px 15px;
          font-size: 14px;
          font-weight: 600;
          cursor: pointer;
          color: #fff;
          transition: opacity 0.15s, transform 0.08s;
        }
        .btn:active { transform: scale(0.98); }
        .btn:disabled { opacity: 0.4; cursor: not-allowed; }
        .btn-primary { background: var(--accent); }
        .btn-secondary { background: var(--surface-2); border-color: var(--border-strong); color: var(--text); }
        .btn-warn { background: rgba(245, 158, 11, 0.2); border-color: rgba(245, 158, 11, 0.45); color: #fcd34d; }
        .btn-danger { background: rgba(239, 68, 68, 0.2); border-color: rgba(239, 68, 68, 0.5); color: #fca5a5; }
        .btn-sm { padding: 6px 10px; font-size: 12px; border-radius: 8px; }

        .progress-wrap {
          height: 6px;
          background: var(--bg);
          border-radius: 999px;
          overflow: hidden;
          margin-top: 10px;
          display: none;
        }
        .progress-bar { height: 100%; width: 0%; background: linear-gradient(90deg, #3b82f6, #10b981); transition: width 0.15s linear; }
        .msg { font-size: 13px; color: var(--muted); margin-top: 8px; min-height: 18px; }
        .msg.err { color: #fca5a5; }
        .msg.ok { color: #6ee7b7; }

        .grid-2 { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; }
        @media (max-width: 520px) { .grid-2 { grid-template-columns: 1fr; } }

        .row {
          display: flex;
          align-items: center;
          justify-content: space-between;
          gap: 12px;
          margin: 10px 0;
        }
        .row label { font-size: 13px; color: var(--muted); min-width: 112px; }
        .row input[type="range"] { flex: 1; accent-color: var(--accent); }
        .val { font-size: 13px; font-variant-numeric: tabular-nums; min-width: 54px; text-align: right; color: var(--text); }

        /* Cadence Telemetry */
        .cadence-box { display: none; margin-top: 12px; padding-top: 12px; border-top: 1px solid var(--border); }
        .cadence-head { display: flex; justify-content: space-between; align-items: baseline; margin-bottom: 10px; }
        .score-big { font-size: 24px; font-weight: 700; font-variant-numeric: tabular-nums; }
        .metric-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 8px 14px; }
        @media (max-width: 500px) { .metric-grid { grid-template-columns: 1fr; } }
        .m-item { font-size: 12px; }
        .m-top { display: flex; justify-content: space-between; color: var(--muted); margin-bottom: 4px; }
        .m-bar { height: 5px; background: var(--bg); border-radius: 999px; overflow: hidden; }
        .m-fill { height: 100%; border-radius: 999px; background: var(--ok); transition: width 0.25s ease; }

        /* Calibration Studio */
        .cal-prompt {
          background: var(--bg);
          border: 1px solid var(--border);
          border-radius: 12px;
          padding: 16px;
          font-family: ui-monospace, "SF Mono", Menlo, monospace;
          font-size: 16px;
          line-height: 1.75;
          letter-spacing: 0.01em;
          user-select: none;
          cursor: text;
          min-height: 132px;
          white-space: pre-wrap;
          word-break: break-word;
        }
        .cal-prompt.focused { border-color: var(--accent); box-shadow: 0 0 0 3px var(--accent-soft); }
        .ch-pend { color: #525d70; }
        .ch-ok { color: #eef2f8; }
        .ch-err { color: #fca5a5; background: rgba(239, 68, 68, 0.22); border-radius: 3px; }
        .ch-cur { border-left: 2px solid var(--accent); margin-left: -2px; color: #c7d2fe; }
        .stat-tiles {
          display: grid;
          grid-template-columns: repeat(4, 1fr);
          gap: 8px;
          margin: 12px 0;
        }
        @media (max-width: 500px) { .stat-tiles { grid-template-columns: repeat(2, 1fr); } }
        .tile {
          background: var(--bg);
          border: 1px solid var(--border);
          border-radius: 10px;
          padding: 10px;
        }
        .tile .k { font-size: 11px; color: var(--muted); text-transform: uppercase; letter-spacing: 0.04em; }
        .tile .v { font-size: 18px; font-weight: 700; margin-top: 4px; font-variant-numeric: tabular-nums; }
        .cal-hidden-input {
          position: fixed;
          opacity: 0;
          pointer-events: none;
          top: -100px;
        }

        /* Profiles list */
        .profile-item {
          background: var(--bg);
          border: 1px solid var(--border);
          border-radius: 12px;
          padding: 12px;
          margin-bottom: 8px;
          display: flex;
          justify-content: space-between;
          align-items: center;
          gap: 10px;
          flex-wrap: wrap;
        }
        .profile-item.selected { border-color: rgba(59, 130, 246, 0.6); }
        .profile-meta h3 { margin: 0 0 4px; font-size: 14.5px; display: flex; align-items: center; gap: 6px; }
        .profile-meta p { margin: 0; font-size: 12px; color: var(--muted); }
        .tag {
          font-size: 10.5px;
          padding: 2px 7px;
          border-radius: 999px;
          background: var(--surface-2);
          border: 1px solid var(--border);
          color: var(--muted);
          font-weight: 600;
        }
        .tag.custom { border-color: rgba(16, 185, 129, 0.45); color: #6ee7b7; }
      </style>
    </head>
    <body>
      <header>
        <div class="brand">
          <img src="/icon.png" alt="HumanTyper" />
          <div>
            <h1>HumanTyper</h1>
            <span>Biomechanical Cadence Studio</span>
          </div>
        </div>
        <div class="badges">
          <span id="layoutBadge" class="pill">Layout: —</span>
          <span id="statusPill" class="pill"><span class="dot"></span>Connecting...</span>
        </div>
      </header>

      <div id="permBanner" class="banner">
        <strong>Accessibility permission required:</strong> Grant access in
        <em>System Settings → Privacy &amp; Security → Accessibility</em> (or <em>Device Control and Data Access</em>) to allow macOS keyboard injection.
      </div>

      <nav class="tabs">
        <button class="tab-btn active" data-tab="type">Type</button>
        <button class="tab-btn" data-tab="calibrate">Calibrate</button>
        <button class="tab-btn" data-tab="profiles">Profiles</button>
      </nav>

      <!-- TAB 1: TYPE -->
      <section id="tab-type" class="panel active">
        <div class="card">
          <div class="card-head">
            <span class="card-title">Input Text</span>
            <div style="display:flex; gap:6px; align-items:center;">
              <span id="charCount" style="font-size:12px; color:var(--dim);">0 chars</span>
              <button id="clearBtn" class="btn btn-secondary btn-sm" type="button">Clear</button>
            </div>
          </div>

          <div class="presets">
            <button class="chip" type="button" data-preset="prose">Prose</button>
            <button class="chip" type="button" data-preset="ts">TypeScript</button>
            <button class="chip" type="button" data-preset="py">Python</button>
            <button class="chip" type="button" data-preset="sh">Shell</button>
            <button class="chip" type="button" data-preset="tr">Turkish</button>
          </div>

          <textarea id="text" placeholder="Type or paste text to inject into the active macOS input field..."></textarea>

          <div class="actions">
            <button id="sendBtn" class="btn btn-primary" type="button">Send</button>
            <button id="pauseBtn" class="btn btn-warn" type="button" disabled>Pause</button>
            <button id="stopBtn" class="btn btn-danger" type="button">Stop</button>
            <button id="previewBtn" class="btn btn-secondary" type="button">Preview</button>
          </div>

          <div class="progress-wrap" id="progWrap"><div class="progress-bar" id="progBar"></div></div>
          <div id="msg" class="msg"></div>

          <div id="cadenceBox" class="cadence-box">
            <div class="cadence-head">
              <div>
                <span class="card-title">Simulated Cadence Telemetry</span>
                <div id="cadenceSummary" style="font-size:12px; color:var(--muted); margin-top:2px;"></div>
              </div>
              <div style="text-align:right;">
                <span id="cadenceScore" class="score-big">—</span>
                <div id="cadenceRating" style="font-size:11px; color:var(--ok); font-weight:600;"></div>
              </div>
            </div>
            <div id="metricGrid" class="metric-grid"></div>
          </div>
        </div>

        <div class="card">
          <div class="card-head">
            <span class="card-title">Cadence Parameters</span>
          </div>

          <div class="grid-2" style="margin-bottom:8px;">
            <div>
              <label style="font-size:12px; color:var(--muted); display:block; margin-bottom:5px;">Typing Profile</label>
              <select id="profileSelect"></select>
            </div>
            <div>
              <label style="font-size:12px; color:var(--muted); display:block; margin-bottom:5px;">Keyboard Layout</label>
              <select id="layoutSelect">
                <option value="auto">Auto-detect (macOS)</option>
                <option value="us">US QWERTY</option>
                <option value="tr-q">Turkish Q (ISO)</option>
                <option value="uk">British (UK ISO)</option>
                <option value="de">German QWERTZ (ISO)</option>
              </select>
            </div>
          </div>

          <div class="row">
            <label for="wpm">Speed (WPM)</label>
            <input id="wpm" type="range" min="25" max="135" step="1" value="68" />
            <span id="wpmVal" class="val">68</span>
          </div>
          <div class="row">
            <label for="rollover">Rollover</label>
            <input id="rollover" type="range" min="0" max="65" step="1" value="28" />
            <span id="rolloverVal" class="val">28%</span>
          </div>
          <div class="row">
            <label for="typo">Typo Rate</label>
            <input id="typo" type="range" min="0" max="8" step="0.5" value="3.5" />
            <span id="typoVal" class="val">3.5%</span>
          </div>
          <div class="row">
            <label for="think">Think Pauses</label>
            <input id="think" type="range" min="0" max="2" step="0.1" value="1.1" />
            <span id="thinkVal" class="val">1.1x</span>
          </div>
          <div class="row">
            <label for="delay">Start Delay</label>
            <input id="delay" type="range" min="0" max="5" step="0.5" value="1.0" />
            <span id="delayVal" class="val">1.0s</span>
          </div>
          <div class="row" style="margin-bottom:2px;">
            <label for="safetyGuard" style="min-width:auto;">Safety Guard (halt on Esc or app switch)</label>
            <input id="safetyGuard" type="checkbox" checked style="width:18px; height:18px; accent-color:var(--accent);" />
          </div>
        </div>
      </section>

      <!-- TAB 2: CALIBRATE -->
      <section id="tab-calibrate" class="panel">
        <div class="card">
          <div class="card-head">
            <span class="card-title">Personal Cadence Calibration</span>
            <div style="display:flex; gap:6px;">
              <button class="chip active" type="button" data-cal-mode="mixed">Mixed</button>
              <button class="chip" type="button" data-cal-mode="prose">Prose</button>
              <button class="chip" type="button" data-cal-mode="code">Code</button>
            </div>
          </div>

          <p style="font-size:13px; color:var(--muted); margin:0 0 12px; line-height:1.45;">
            Click the box below and type naturally at your normal pace. HumanTyper measures your dwell times, inter-key intervals, rollover rate, and personal bigram timings directly in the browser.
          </p>

          <div id="calPrompt" class="cal-prompt" tabindex="0"></div>
          <input id="calInput" class="cal-hidden-input" type="text" autocomplete="off" autocorrect="off" autocapitalize="off" spellcheck="false" />

          <div class="stat-tiles">
            <div class="tile"><div class="k">Live WPM</div><div id="calWpm" class="v">—</div></div>
            <div class="tile"><div class="k">Keystrokes</div><div id="calKeys" class="v">0</div></div>
            <div class="tile"><div class="k">Med Dwell</div><div id="calDwell" class="v">—</div></div>
            <div class="tile"><div class="k">Rollover</div><div id="calRoll" class="v">—</div></div>
          </div>

          <div style="display:flex; gap:8px; flex-wrap:wrap; align-items:center;">
            <input id="calName" type="text" value="personal" placeholder="Profile name (e.g. personal)" style="flex:1; min-width:150px;" />
            <button id="calSaveBtn" class="btn btn-primary" type="button" disabled>Save Profile</button>
            <button id="calResetBtn" class="btn btn-secondary" type="button">Restart</button>
          </div>
          <div id="calMsg" class="msg"></div>
        </div>
      </section>

      <!-- TAB 3: PROFILES -->
      <section id="tab-profiles" class="panel">
        <div class="card">
          <div class="card-head">
            <span class="card-title">Saved &amp; Built-in Profiles</span>
            <div style="display:flex; gap:6px;">
              <input id="importFile" type="file" accept=".json,application/json" style="display:none;" />
              <button id="importBtn" class="btn btn-secondary btn-sm" type="button">Import JSON</button>
            </div>
          </div>
          <div id="profilesList"></div>
          <div id="profMsg" class="msg"></div>
        </div>
      </section>

      <script>
        const $ = id => document.getElementById(id);

        // --- Tabs ---
        document.querySelectorAll('.tab-btn').forEach(btn => {
          btn.addEventListener('click', () => {
            document.querySelectorAll('.tab-btn').forEach(b => b.classList.remove('active'));
            document.querySelectorAll('.panel').forEach(p => p.classList.remove('active'));
            btn.classList.add('active');
            $('tab-' + btn.dataset.tab).classList.add('active');
            if (btn.dataset.tab === 'profiles') loadProfiles();
            if (btn.dataset.tab === 'calibrate') focusCalibration();
          });
        });

        // --- Presets ---
        const PRESETS = {
          prose: "Good engineering tools feel effortless: they respect your rhythm, stay out of the way, and do exactly what you expect.",
          ts: `async function verifySignature(payload: string, secret: string): Promise<boolean> {\n  const expected = await hmacSha256(payload, secret);\n  return timingSafeEqual(expected, received);\n}`,
          py: `def summarize_metrics(items: list[float]) -> dict:\n    if not items:\n        return {"count": 0, "avg": 0.0}\n    return {"count": len(items), "avg": round(sum(items) / len(items), 2)}`,
          sh: `git status && git diff --stat\nswift test --parallel`,
          tr: "Merhaba, şu an Türkçe Q klavye düzeni ve biyomekanik ritim modeli ile doğal bir test metni yazdırıyorum."
        };

        const textEl = $('text');
        const updateCharCount = () => { $('charCount').textContent = `${textEl.value.length} chars`; };
        textEl.addEventListener('input', updateCharCount);
        document.querySelectorAll('[data-preset]').forEach(btn => {
          btn.addEventListener('click', () => {
            textEl.value = PRESETS[btn.dataset.preset] || '';
            updateCharCount();
            textEl.focus();
          });
        });
        $('clearBtn').addEventListener('click', () => { textEl.value = ''; updateCharCount(); textEl.focus(); });

        // --- Sliders ---
        const sliders = [
          ['wpm', v => v],
          ['rollover', v => v + '%'],
          ['typo', v => Number(v).toFixed(1) + '%'],
          ['think', v => Number(v).toFixed(1) + 'x'],
          ['delay', v => Number(v).toFixed(1) + 's']
        ];
        sliders.forEach(([id, fmt]) => {
          const el = $(id), val = $(id + 'Val');
          const sync = () => { val.textContent = fmt(el.value); };
          el.addEventListener('input', sync);
          sync();
        });

        let profilesCache = [];
        let selectedProfileName = localStorage.getItem('ht_profile') || '';

        function applyProfileToSliders(p) {
          if (!p) return;
          $('wpm').value = Math.round(p.estimatedWPM || 68);
          $('rollover').value = Math.round((p.rolloverRate || 0.25) * 100);
          $('typo').value = (Math.round((p.typoRate || 0.03) * 200) / 2).toFixed(1);
          $('think').value = (p.thinkFactor ?? 1.0).toFixed(1);
          sliders.forEach(([id, fmt]) => { $(id + 'Val').textContent = fmt($(id).value); });
        }

        async function loadProfiles() {
          try {
            const res = await fetch('/api/profiles');
            profilesCache = await res.json();
            const sel = $('profileSelect');
            sel.innerHTML = '';
            profilesCache.forEach(p => {
              const opt = document.createElement('option');
              opt.value = p.name;
              opt.textContent = `${p.name} (${Math.round(p.estimatedWPM)} WPM${p.isBuiltin ? ' · built-in' : ' · custom'})`;
              sel.appendChild(opt);
            });
            if (selectedProfileName && profilesCache.some(p => p.name === selectedProfileName)) {
              sel.value = selectedProfileName;
            } else if (profilesCache.length > 0) {
              selectedProfileName = profilesCache[0].name;
              sel.value = selectedProfileName;
            }
            applyProfileToSliders(profilesCache.find(p => p.name === sel.value));
            renderProfilesList();
          } catch {}
        }

        $('profileSelect').addEventListener('change', () => {
          selectedProfileName = $('profileSelect').value;
          localStorage.setItem('ht_profile', selectedProfileName);
          applyProfileToSliders(profilesCache.find(p => p.name === selectedProfileName));
          renderProfilesList();
        });

        function renderProfilesList() {
          const list = $('profilesList');
          list.innerHTML = '';
          profilesCache.forEach(p => {
            const div = document.createElement('div');
            div.className = 'profile-item' + (p.name === selectedProfileName ? ' selected' : '');
            const bgCount = p.bigramMedianIKIMs ? Object.keys(p.bigramMedianIKIMs).length : 0;
            div.innerHTML = `
              <div class="profile-meta">
                <h3>${p.name} <span class="tag ${p.isBuiltin ? '' : 'custom'}">${p.isBuiltin ? 'Built-in' : 'Custom'}</span></h3>
                <p>${Math.round(p.estimatedWPM)} WPM · Dwell ${p.medianDwellMs}ms · IKI ${p.medianIKIMs}ms · Rollover ${Math.round(p.rolloverRate * 100)}% · ${bgCount} bigrams</p>
              </div>
              <div style="display:flex; gap:6px;">
                <button class="btn btn-primary btn-sm" data-use="${p.name}">Use</button>
                <button class="btn btn-secondary btn-sm" data-export="${p.name}">Export</button>
                ${p.isBuiltin ? '' : `<button class="btn btn-danger btn-sm" data-del="${p.name}">Delete</button>`}
              </div>`;
            list.appendChild(div);
          });

          list.querySelectorAll('[data-use]').forEach(b => b.onclick = () => {
            selectedProfileName = b.dataset.use;
            localStorage.setItem('ht_profile', selectedProfileName);
            $('profileSelect').value = selectedProfileName;
            applyProfileToSliders(profilesCache.find(p => p.name === selectedProfileName));
            document.querySelector('[data-tab="type"]').click();
          });

          list.querySelectorAll('[data-export]').forEach(b => b.onclick = () => {
            const p = profilesCache.find(x => x.name === b.dataset.export);
            if (!p) return;
            const blob = new Blob([JSON.stringify(p, null, 2)], { type: 'application/json' });
            const a = document.createElement('a');
            a.href = URL.createObjectURL(blob);
            a.download = `${p.name}.humantyper.json`;
            a.click();
          });

          list.querySelectorAll('[data-del]').forEach(b => b.onclick = async () => {
            const name = b.dataset.del;
            const res = await fetch('/api/profiles/' + encodeURIComponent(name), { method: 'DELETE' });
            if (res.ok) {
              $('profMsg').className = 'msg ok';
              $('profMsg').textContent = `Deleted profile "${name}".`;
              loadProfiles();
            }
          });
        }

        $('importBtn').onclick = () => $('importFile').click();
        $('importFile').onchange = async e => {
          const file = e.target.files[0];
          if (!file) return;
          try {
            const text = await file.text();
            const res = await fetch('/api/profiles/import', {
              method: 'POST',
              headers: { 'Content-Type': 'application/json' },
              body: text
            });
            const data = await res.json();
            if (!res.ok) throw new Error(data.error || 'Import failed');
            $('profMsg').className = 'msg ok';
            $('profMsg').textContent = `Imported profile "${data.name}".`;
            selectedProfileName = data.name;
            localStorage.setItem('ht_profile', selectedProfileName);
            await loadProfiles();
          } catch (err) {
            $('profMsg').className = 'msg err';
            $('profMsg').textContent = err.message;
          }
          e.target.value = '';
        };

        // --- Send / Preview / Pause / Stop ---
        function currentPayload() {
          return {
            text: textEl.value,
            profile: $('profileSelect').value || undefined,
            layout: $('layoutSelect').value,
            wpm: Number($('wpm').value),
            rolloverRate: Number($('rollover').value) / 100,
            typoRate: Number($('typo').value) / 100,
            thinkFactor: Number($('think').value),
            delay: Number($('delay').value),
            safetyGuard: $('safetyGuard').checked
          };
        }

        function renderCadence(stats) {
          const c = stats.cadence;
          if (!c) return;
          $('cadenceBox').style.display = 'block';
          $('cadenceScore').textContent = c.overallScore.toFixed(2);
          $('cadenceScore').style.color = c.overallScore >= 0.72 ? '#34d399' : (c.overallScore >= 0.52 ? '#fbbf24' : '#f87171');
          $('cadenceRating').textContent = c.rating;
          $('cadenceRating').style.color = $('cadenceScore').style.color;
          $('cadenceSummary').textContent = `${stats.effectiveWPM.toFixed(1)} WPM · ${(stats.durationMs / 1000).toFixed(1)}s · ${stats.typoCount} typos · ${stats.thinkPauseCount} pauses · ${stats.rolloverCount} rollovers`;

          const rows = [
            ['Dwell Variance', c.dwellVarianceScore],
            ['Flight Fit', c.flightFitScore],
            ['Timing Entropy', c.timingEntropyScore],
            ['Correction Ratio', c.correctionRatioScore],
            ['Burst Regularity', c.burstRegularityScore],
            ['Rollover Rate', c.rolloverScore]
          ];
          $('metricGrid').innerHTML = rows.map(([label, score]) => {
            const pct = Math.round(score * 100);
            const color = score >= 0.70 ? '#10b981' : (score >= 0.45 ? '#f59e0b' : '#ef4444');
            return `<div class="m-item">
              <div class="m-top"><span>${label}</span><span>${score.toFixed(2)}</span></div>
              <div class="m-bar"><div class="m-fill" style="width:${pct}%; background:${color};"></div></div>
            </div>`;
          }).join('');
        }

        $('previewBtn').onclick = async () => {
          if (!textEl.value) return;
          $('msg').className = 'msg';
          $('msg').textContent = 'Simulating schedule...';
          try {
            const res = await fetch('/api/preview', {
              method: 'POST',
              headers: { 'Content-Type': 'application/json' },
              body: JSON.stringify(currentPayload())
            });
            const data = await res.json();
            if (!res.ok) throw new Error(data.error || 'Preview failed');
            renderCadence(data);
            $('msg').textContent = `Preview ready (${data.totalKeystrokes} keystrokes, ~${(data.durationMs / 1000).toFixed(1)}s)`;
          } catch (e) {
            $('msg').className = 'msg err';
            $('msg').textContent = e.message;
          }
        };

        async function sendText() {
          if (!textEl.value) return;
          $('msg').className = 'msg';
          $('msg').textContent = 'Starting...';
          try {
            const res = await fetch('/api/send', {
              method: 'POST',
              headers: { 'Content-Type': 'application/json' },
              body: JSON.stringify(currentPayload())
            });
            const data = await res.json();
            if (!res.ok) {
              $('msg').className = 'msg err';
              $('msg').textContent = data.error || 'Error';
              return;
            }
            if (data.stats) renderCadence(data.stats);
            $('msg').className = 'msg ok';
            $('msg').textContent = `Typing (~${data.estimatedSeconds.toFixed(1)}s, ${data.totalKeystrokes} keystrokes)`;
            pollStatus();
          } catch {
            $('msg').className = 'msg err';
            $('msg').textContent = 'Unable to reach HumanTyper server';
          }
        }

        $('sendBtn').onclick = sendText;
        textEl.addEventListener('keydown', e => {
          if ((e.metaKey || e.ctrlKey) && e.key === 'Enter') { e.preventDefault(); sendText(); }
        });

        let currentlyPaused = false;
        $('pauseBtn').onclick = async () => {
          const ep = currentlyPaused ? '/api/resume' : '/api/pause';
          await fetch(ep, { method: 'POST' });
          pollStatus();
        };

        $('stopBtn').onclick = async () => {
          await fetch('/api/stop', { method: 'POST' });
          $('msg').className = 'msg';
          $('msg').textContent = 'Stopped.';
          pollStatus();
        };

        async function pollStatus() {
          try {
            const res = await fetch('/api/status');
            const s = await res.json();
            $('layoutBadge').textContent = `macOS: ${(s.detectedLayout || 'us').toUpperCase()}`;
            $('permBanner').style.display = s.accessibility ? 'none' : 'block';

            const pill = $('statusPill');
            currentlyPaused = !!s.paused;
            if (!s.accessibility) {
              pill.className = 'pill warn';
              pill.innerHTML = '<span class="dot"></span>Permission Needed';
            } else if (s.paused) {
              pill.className = 'pill warn';
              pill.innerHTML = '<span class="dot"></span>Paused';
            } else if (s.typing) {
              const pct = s.total > 0 ? Math.min(100, Math.round((s.completed / s.total) * 100)) : 0;
              pill.className = 'pill active';
              pill.innerHTML = `<span class="dot"></span>Typing ${pct}%`;
            } else {
              pill.className = 'pill ok';
              pill.innerHTML = '<span class="dot"></span>Ready';
            }

            $('sendBtn').disabled = s.typing;
            $('pauseBtn').disabled = !s.typing;
            $('pauseBtn').textContent = s.paused ? 'Resume' : 'Pause';

            if (s.typing && s.total > 0) {
              $('progWrap').style.display = 'block';
              $('progBar').style.width = Math.min(100, Math.round((s.completed / s.total) * 100)) + '%';
            } else {
              $('progWrap').style.display = 'none';
            }

            if (s.lastError) {
              $('msg').className = 'msg err';
              $('msg').textContent = s.lastError;
            }
          } catch {
            $('statusPill').className = 'pill err';
            $('statusPill').innerHTML = '<span class="dot"></span>Offline';
          }
        }

        // --- Calibration Studio ---
        const CAL_PROMPTS = {
          mixed: 'The quick brown fox jumps over a lazy dog while testing natural cadence. const rate = Math.round(total / elapsed); return { status: "ok", rate };',
          prose: 'Every person types with a distinct rhythm shaped by finger reach, alternating hands, short bursts of familiar words, and brief pauses between thoughts.',
          code: 'function computeWindow(values: number[], limit: number): number[] { return values.filter(v => v >= 0 && v <= limit).sort((a, b) => a - b); }'
        };

        let calMode = 'mixed';
        let calTarget = CAL_PROMPTS.mixed;
        let calTyped = '';
        let calSamples = [];
        let calDownMap = {};
        let calDwells = [];
        let calRollElig = 0, calRollObs = 0;
        let calPrevCode = null, calPrevUp = null, calStartMs = null;

        const calPromptEl = $('calPrompt');
        const calInputEl = $('calInput');

        function focusCalibration() {
          calPromptEl.classList.add('focused');
          calInputEl.focus();
        }
        calPromptEl.addEventListener('click', focusCalibration);
        calInputEl.addEventListener('blur', () => calPromptEl.classList.remove('focused'));
        calInputEl.addEventListener('focus', () => calPromptEl.classList.add('focused'));

        function renderCalPrompt() {
          const esc = c => c.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
          let html = '';
          for (let i = 0; i < calTarget.length; i++) {
            const ch = esc(calTarget[i]);
            if (i < calTyped.length) {
              const cls = calTyped[i] === calTarget[i] ? 'ch-ok' : 'ch-err';
              html += `<span class="${cls}">${ch}</span>`;
            } else if (i === calTyped.length) {
              html += `<span class="ch-cur">${ch}</span>`;
            } else {
              html += `<span class="ch-pend">${ch}</span>`;
            }
          }
          calPromptEl.innerHTML = html;
        }

        function updateCalStats() {
          const downCount = calSamples.filter(s => s.type === 'down').length;
          $('calKeys').textContent = downCount;
          if (calStartMs && calTyped.length > 5) {
            const elapsedMin = (performance.now() - calStartMs) / 60000;
            if (elapsedMin > 0.01) $('calWpm').textContent = Math.round((calTyped.length / 5) / elapsedMin);
          }
          if (calDwells.length >= 3) {
            const s = [...calDwells].sort((a, b) => a - b);
            $('calDwell').textContent = Math.round(s[Math.floor(s.length / 2)]) + 'ms';
          }
          if (calRollElig >= 3) {
            $('calRoll').textContent = Math.round((calRollObs / calRollElig) * 100) + '%';
          }
          $('calSaveBtn').disabled = downCount < 25;
        }

        function resetCalibration() {
          calTarget = CAL_PROMPTS[calMode];
          calTyped = '';
          calSamples = [];
          calDownMap = {};
          calDwells = [];
          calRollElig = 0;
          calRollObs = 0;
          calPrevCode = null;
          calPrevUp = null;
          calStartMs = null;
          calInputEl.value = '';
          $('calWpm').textContent = '—';
          $('calKeys').textContent = '0';
          $('calDwell').textContent = '—';
          $('calRoll').textContent = '—';
          $('calSaveBtn').disabled = true;
          $('calMsg').textContent = '';
          renderCalPrompt();
        }

        document.querySelectorAll('[data-cal-mode]').forEach(btn => {
          btn.onclick = () => {
            document.querySelectorAll('[data-cal-mode]').forEach(b => b.classList.remove('active'));
            btn.classList.add('active');
            calMode = btn.dataset.calMode;
            resetCalibration();
            focusCalibration();
          };
        });

        calInputEl.addEventListener('keydown', e => {
          if (e.repeat) return;
          const now = performance.now();
          if (!calStartMs) calStartMs = now;
          calSamples.push({ type: 'down', key: e.key, code: e.code || e.key, tsMs: now });

          const code = e.code || e.key;
          if (e.key.length === 1 || e.key === 'Backspace') {
            if (calPrevCode && calPrevCode !== code) {
              calRollElig++;
              if (calDownMap[calPrevCode] !== undefined || (calPrevUp && now < calPrevUp)) calRollObs++;
            }
            calDownMap[code] = now;
            calPrevCode = code;
          }

          if (e.key === 'Backspace') {
            e.preventDefault();
            calTyped = calTyped.slice(0, -1);
          } else if (e.key.length === 1 && !e.metaKey && !e.ctrlKey) {
            e.preventDefault();
            if (calTyped.length < calTarget.length) calTyped += e.key;
          }

          renderCalPrompt();
          updateCalStats();
          if (calTyped.length >= calTarget.length) {
            $('calMsg').className = 'msg ok';
            $('calMsg').textContent = 'Sample complete! Click "Save Profile" to store your personal cadence.';
          }
        });

        calInputEl.addEventListener('keyup', e => {
          const now = performance.now();
          const code = e.code || e.key;
          calSamples.push({ type: 'up', key: e.key, code, tsMs: now });
          if (calDownMap[code] !== undefined) {
            const d = now - calDownMap[code];
            delete calDownMap[code];
            if (d >= 20 && d <= 350) calDwells.push(d);
          }
          if (code === calPrevCode) calPrevUp = now;
          updateCalStats();
        });

        $('calResetBtn').onclick = () => { resetCalibration(); focusCalibration(); };

        $('calSaveBtn').onclick = async () => {
          const name = ($('calName').value || 'personal').trim();
          $('calMsg').className = 'msg';
          $('calMsg').textContent = 'Computing & saving profile...';
          try {
            const res = await fetch('/api/calibrate', {
              method: 'POST',
              headers: { 'Content-Type': 'application/json' },
              body: JSON.stringify({ name, save: true, samples: calSamples })
            });
            const profile = await res.json();
            if (!res.ok) throw new Error(profile.error || 'Calibration failed');
            selectedProfileName = profile.name;
            localStorage.setItem('ht_profile', selectedProfileName);
            await loadProfiles();
            const bgCount = Object.keys(profile.bigramMedianIKIMs || {}).length;
            $('calMsg').className = 'msg ok';
            $('calMsg').textContent = `Saved "${profile.name}": ${profile.estimatedWPM} WPM · ${profile.medianDwellMs}ms dwell · ${Math.round(profile.rolloverRate * 100)}% rollover · ${bgCount} bigrams.`;
          } catch (err) {
            $('calMsg').className = 'msg err';
            $('calMsg').textContent = err.message;
          }
        };

        // Init
        resetCalibration();
        loadProfiles();
        pollStatus();
        setInterval(pollStatus, 750);
      </script>
    </body>
    </html>
    """
}
