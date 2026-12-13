<p align="center">
  <img src="assets/logo.png" alt="HumanTyper Logo" width="128" />
</p>

<h1 align="center">HumanTyper</h1>

<p align="center">
  <strong>Biomechanical human-cadence typing engine, personal calibration studio, and LAN PWA remote typer for macOS — written in pure Swift with zero external dependencies.</strong>
</p>

<p align="center">
  <a href="https://agmmnn.github.io/humantyper"><img src="https://img.shields.io/badge/studio-Calibration%20Studio-f97316" alt="Online Calibration Studio" /></a>
  <img src="https://img.shields.io/badge/platform-macOS%2013%2B-black?logo=apple" alt="macOS 13+" />
  <img src="https://img.shields.io/badge/Swift-5.9%2B-F05138?logo=swift&logoColor=white" alt="Swift 5.9+" />
  <img src="https://img.shields.io/badge/dependencies-zero-10b981" alt="Zero Dependencies" />
  <img src="https://img.shields.io/badge/license-MIT-3b82f6" alt="MIT License" />
</p>

<p align="center">
  <img src="assets/demo.svg" alt="HumanTyper Live Typing & Cadence Telemetry Demo" width="100%" />
</p>

---

HumanTyper injects realistic macOS keyboard events (`CGEvent` with native `CGKeyCode`, `flagsChanged` modifiers, and Unicode payloads) driven by HCI motor-control modeling: log-normal dwell & flight distributions, hand/finger biomechanics, overlapping rollover keypresses, AR(1) tempo drift, semantic thinking pauses, and realistic three-mode typo corrections.

> Ideal for product demos, screencast live-coding, UX/QA automation, accessibility workflows, HCI keystroke-dynamics research, and remote LAN phone-to-Mac typing.

---

## Highlights

- **Zero External Dependencies:** Single compiled Swift binary powered by native macOS `CoreGraphics`, `Carbon`, `Network.framework`, and `CoreImage`.
- **Web Calibration Studio (`/calibrate`):** Type a 60-second sample in your browser to extract your own personal **dwell time, IKI distribution, rollover rate, typo rate, and bigram latency map** into reusable JSON profiles.
- **5 Built-in HCI Profiles:** Ready out of the box (`developer`, `relaxed-dev` empirically measured from 1,015 real keystrokes, `casual`, `fast-touch`, `hunt-and-peck`).
- **Built-in Cadence Telemetry:** Preview any schedule (`--dry-run` or Web UI **Preview**) with real-time scores for *Dwell Variance*, *Flight Fit*, *Timing Entropy*, *Correction Ratio*, *Burst Regularity*, and *Rollover Rate*.
- **Multi-Layout + Auto-Detection:** Automatically reads macOS's active input source (`TISCopyCurrentKeyboardInputSource`) with full physical keycode & modifier maps for **US QWERTY**, **Turkish Q (ISO + Option layer)**, **British (UK ISO)**, and **German QWERTZ (ISO)**.
- **Safety Guard + Pause / Resume:** Automatically halts typing if you press **`Esc`** or switch applications, cleanly releasing any held modifiers (`Shift` / `Option`).
- **LAN Mobile PWA + Terminal QR Code:** Run `humantyper serve` and scan the terminal QR code from your phone to type onto your Mac over local Wi-Fi—with **Send**, **Pause / Resume**, and **Stop**.
- **Custom Static Companion Apps (`--web-root` / `~/.config/humantyper/www`):** Mount any local HTML/JS/JSON folder or symlink alongside Studio & `/api/*` on the same port—zero CORS, single server, with directory index resolution and path-traversal protection.

---

## Quick Start

### Requirements
- macOS 13+ (Apple Silicon or Intel)
- Swift 5.9+ (Xcode Command Line Tools)

### Build & Install

#### Option A: Prebuilt macOS Universal Binary (GitHub Releases)

Download the latest `humantyper-v*-macos-universal.tar.gz` (Apple Silicon + Intel) from the [Releases](../../releases) page:

```bash
tar -xzf humantyper-v*-macos-universal.tar.gz
cp humantyper-v*-macos-universal/humantyper /usr/local/bin/humantyper
```

#### Option B: Interactive Installer & Customizer (Build from Source)

Use [scripts/install.sh](scripts/install.sh) to build and install with your preferred CLI/process name, install directory, and optional `launchd` background service—without modifying tracked source files:

```bash
git clone https://github.com/agmmnn/humantyper.git
cd humantyper

# Interactive wizard (choose binary name, install path, optional LaunchAgent & port)
./scripts/install.sh
```

Or run non-interactively with flags:

```bash
# Custom name & user-local directory (no sudo required)
./scripts/install.sh --name ht --prefix "$HOME/.local/bin" --no-service --yes

# Custom name + automatic macOS LaunchAgent on port 8765
./scripts/install.sh --name mytyper --prefix /usr/local/bin --service --port 8765 --yes

# Cleanly remove binary and LaunchAgent anytime
./scripts/install.sh --uninstall --name mytyper --prefix /usr/local/bin --yes
```

#### Option C: Manual SwiftPM Build

```bash
git clone https://github.com/agmmnn/humantyper.git
cd humantyper
swift build -c release

# Optional: install globally into PATH
cp .build/release/humantyper /usr/local/bin/humantyper
```

### Grant macOS Accessibility Permission

To inject keyboard events into other apps, macOS requires Accessibility permission for your terminal (or the `humantyper` binary if running via `launchd`):

```bash
humantyper --open-settings
```

Enable access under **System Settings → Privacy & Security → Accessibility** *(labeled **Device Control and Data Access** on newer macOS releases)*.

---

## Usage

### 1. Launch Web & Mobile PWA Studio (Recommended)

```bash
humantyper serve --port 8765
```

<p align="center">
  <img src="assets/pwa-demo.svg" alt="HumanTyper iPhone PWA to macOS Local Wi-Fi Demo" width="100%" />
</p>

This prints your Local / LAN / Bonjour URLs plus a scannable terminal QR code. Open the URL in your desktop or phone browser to access all 3 Studio tabs:

1. **Type** — Type/paste text or code presets, inspect live **Cadence Telemetry** via **Preview**, and control live typing with **Send / Pause / Stop**.
2. **Calibrate** — Complete a short Monkeytype-style typing sample to capture your personal cadence & bigram timings and save it as a named profile (`~/.config/humantyper/profiles/<name>.json`).
3. **Profiles** — Switch between custom and built-in profiles, export JSON, or import shared profiles.

### 2. CLI Examples

```bash
# Dry-run with full event timeline and 6-metric cadence telemetry (no keys sent)
humantyper --text "Hello, world! Testing biomechanical cadence." --profile developer --seed 42 --dry-run

# Machine-readable JSON telemetry
humantyper --text "const ok = verify(payload);" --dry-run --json

# Type into the currently focused macOS window after a 3-second countdown
humantyper --text "Hello from HumanTyper!" --profile developer --delay 3

# Type a file using your calibrated personal profile
humantyper --file snippet.ts --profile personal --think 1.4

# Pipe from stdin
pbpaste | humantyper --profile casual

# List available built-in and custom profiles
humantyper profiles

# Calibrate from a generic JSONL keystroke log ({type, key, code, tsMs})
humantyper calibrate --from keystrokes.jsonl --name personal
```

---

## Built-in Profiles

| Profile | Speed | Median Dwell | Rollover | Characteristics |
| :--- | :---: | :---: | :---: | :--- |
| `developer` | ~68 WPM | 84 ms | 28% | Balanced touch-typing with code-block pauses and delayed corrections |
| `relaxed-dev` *(measured)* | ~48 WPM | 89 ms | 9% | Empirically measured from a real 1,015-keystroke coding session (80 real bigrams; also in [examples/profiles/relaxed-dev.humantyper.json](examples/profiles/relaxed-dev.humantyper.json)) |
| `casual` | ~48 WPM | 92 ms | 12% | Relaxed everyday cadence with sentence-boundary pauses |
| `fast-touch` | ~94 WPM | 74 ms | 46% | Skilled touch typist with crisp dwell and frequent alternating-hand rollover |
| `hunt-and-peck` | ~32 WPM | 104 ms | 2% | Deliberate cadence with near-zero rollover and wider IKI variance |

---

## Architecture

```text
Text Input
  │
  ▼
KeyboardLayout (US / TR-Q / UK / DE + Auto-Detect via Carbon TIS)
  │  Physical CGKeyCode, Shift/Option modifiers, Hand/Finger, Neighbor Grid
  ▼
TypingScheduler (Biomechanical + Cognitive Engine)
  │  • Log-normal dwell (per-finger weighted) & IKI
  │  • Alternating-hand speedup & same-finger penalty
  │  • Personal / built-in bigram lookup + AR(1) tempo drift
  │  • Overlapping rollover scheduling (chronologically sorted)
  │  • 3-mode typos (neighbor, delayed overshoot, transposition) + rapid Backspace burst
  │  • Probabilistic semantic thinking pauses (blocks, assignments, sentences)
  ▼
CadenceAnalyzer ──► 6-Metric Telemetry Report (--dry-run / /api/preview)
  │
  ▼
EventDispatcher + SafetyGuard (macOS CoreGraphics)
  • Sub-millisecond monotonic wait loop
  • Pause / Resume / Cancel with guaranteed modifier release
  • Auto-halt on Escape key or active application switch
```

See [docs/science.md](docs/science.md) for the mathematical and HCI foundations behind the scheduler and cadence metrics, and [examples/sample-cadence.csv](examples/sample-cadence.csv) for a real exported keystroke schedule (`timestamp_ms`, `event`, `keycode_hex`, `flags`, `dwell_ms`, `iki_ms`).

---

## HTTP API (`humantyper serve`)

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/` | Embedded 3-tab Web & Mobile PWA Studio |
| `GET` | `/api/status` | Live typing/pause progress, Accessibility status, detected macOS layout |
| `POST` | `/api/preview` | Generate schedule & 6-metric `CadenceReport` without injecting keys |
| `POST` | `/api/send` | Start typing `{ text, profile?, layout?, wpm?, rolloverRate?, typoRate?, thinkFactor?, delay?, safetyGuard? }` |
| `POST` | `/api/pause` | Pause active typing (releases held modifiers cleanly) |
| `POST` | `/api/resume` | Resume paused typing |
| `POST` | `/api/stop` | Cancel active typing immediately |
| `GET` | `/api/profiles` | List all custom and built-in profiles |
| `POST` | `/api/calibrate` | Extract & optionally save a `TypingProfile` from browser keystroke samples |
| `POST` | `/api/profiles/import` | Import a `TypingProfile` JSON |
| `DELETE` | `/api/profiles/:name` | Delete a saved custom profile |
| `GET`/`HEAD` | `/*` *(optional)* | Static companion app files from `--web-root` or `~/.config/humantyper/www` (if present) |

### Serving Custom Companion Web Apps (Single Port, Zero CORS)

If you have a custom local web app (such as a teleprompter, demo script runner, or QA dashboard) that calls HumanTyper's `/api/send`, `/api/status`, and `/api/stop` endpoints, you can serve it directly from HumanTyper on the same port—no second HTTP server or CORS setup required:

```bash
# Option 1: Auto-discover on every launch (works with zero CLI flags / launchd)
mkdir -p ~/.config/humantyper
ln -s /path/to/your/web-app ~/.config/humantyper/www
humantyper serve

# Option 2: Pass an explicit directory per run
humantyper serve --web-root /path/to/your/web-app
```

HumanTyper's built-in Studio (`/`) and REST endpoints (`/api/*`) always remain available, while any other `GET`/`HEAD` path resolves safely inside your mounted directory (with automatic directory trailing-slash redirects, `index.html` lookup, hidden dotfile blocking, and symlink-safe path-traversal protection).

---

## Online Calibration Studio (`web/`)

A standalone, zero-backend static web app lives in [web/index.html](web/index.html) so users can calibrate their personal typing cadence in the browser—even before installing `humantyper`—and export a ready-to-use `*.humantyper.json` profile with a live bigram speed heatmap.

Deploy `web/` in one step to any static host:
- **GitHub Pages:** Automatically deployed from `web/` via [.github/workflows/pages.yml](.github/workflows/pages.yml) (enable *Settings → Pages → GitHub Actions*).
- **Vercel / Cloudflare Pages:** Connect the repository and set the Output / Root Directory to `web` (no build command needed).

---

## Background Service (`launchd`)

A generic template is provided in [examples/launchd.plist.template](examples/launchd.plist.template). Copy it to `~/Library/LaunchAgents/com.humantyper.agent.plist` and load it with:

```bash
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.humantyper.agent.plist
```

---

## Development, Tests & Releases

```bash
swift build
swift test --parallel
```

To publish a new automated macOS Universal release via GitHub Actions (`.github/workflows/release.yml`), push a version tag:

```bash
git tag v1.0.0
git push origin v1.0.0
```

## License

MIT — see [LICENSE](LICENSE).
