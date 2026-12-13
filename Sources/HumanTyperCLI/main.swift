import Foundation
import HumanTyperCore

private let appVersion = "1.0.2"

struct CLIOptions {
    var subcommand: String? = nil
    var port: UInt16 = 8765
    var noQR: Bool = false
    var webRoot: String? = nil
    var calibrateFrom: String? = nil
    var calibrateName: String = "personal"
    var calibrateOut: String? = nil
    var profileArg: String? = nil
    var layoutArg: String = "auto"
    var text: String? = nil
    var filePath: String? = nil
    var wpm: Double? = nil
    var delaySeconds: Double = 2.5
    var typoRate: Double? = nil
    var rolloverRate: Double? = nil
    var thinkFactor: Double? = nil
    var seed: UInt64? = nil
    var safetyGuard: Bool = true
    var dryRun: Bool = false
    var jsonOutput: Bool = false
    var openSettings: Bool = false
    var showVersion: Bool = false
    var showHelp: Bool = false
}

func printUsage() {
    print("""
    humantyper \(appVersion) — Biomechanical human-cadence typing engine & PWA studio for macOS

    USAGE:
      humantyper                                  Start Web & Mobile PWA Studio (default port 8765)
      humantyper serve [--port 8765] [--layout auto|us|tr-q|uk|de] [--profile <name|path>] [--web-root <dir>] [--no-qr]
      humantyper profiles
      humantyper calibrate [--from <keystrokes.jsonl>] [--name personal] [--out <path>]
      humantyper --text "Hello world!" [options]
      humantyper --file script.ts [options]
      echo "Hello" | humantyper [options]

    COMMANDS:
      serve, s              Start the local Web & Mobile PWA Studio (Type / Calibrate / Profiles)
      profiles              List built-in and saved personal typing profiles
      calibrate             Calibrate a personal profile from a JSONL log (or launch Web Studio)

    OPTIONS:
      -p, --port <uint16>        Server port for `serve` (default: 8765)
      --web-root <dir>           Serve custom static web apps alongside Studio & /api/*
                                 (auto-mounts ~/.config/humantyper/www if present)
      --no-qr                    Disable ASCII QR code output in `serve` mode
      --profile <name|path>      Built-in (developer, relaxed-dev, casual, fast-touch, hunt-and-peck),
                                 saved profile name, or path to a JSON profile
      --layout <auto|us|tr-q|uk|de>
                                 Keyboard layout (default: auto-detect active macOS input source)
      --text <string>            Text to type
      --file <path>              Read text from a UTF-8 file
      --wpm <double>             Override target speed in WPM
      --rollover <0..1>          Override alternating-hand rollover probability
      --typo-rate <0..1>         Override typo + correction rate
      --think <0..3>             Override semantic thinking pause multiplier (0 = off)
      --delay <seconds>          Countdown before typing starts (default: 2.5)
      --seed <uint64>            Deterministic RNG seed for reproducible schedules
      --no-safety-guard          Disable automatic halt on Escape key or active app switch
      --dry-run                  Simulate schedule and print telemetry without injecting keys
      --json                     Output `--dry-run` stats and cadence telemetry as JSON
      --open-settings            Open macOS Privacy & Security → Accessibility settings pane
      -v, --version              Print version
      -h, --help                 Show this help message
    """)
}

func parseArgs(_ args: [String]) -> CLIOptions {
    var opts = CLIOptions()
    var i = 1
    while i < args.count {
        let arg = args[i]
        switch arg {
        case "serve", "s":
            opts.subcommand = "serve"
        case "profiles":
            opts.subcommand = "profiles"
        case "calibrate":
            opts.subcommand = "calibrate"
        case "-h", "--help":
            opts.showHelp = true
        case "-v", "--version":
            opts.showVersion = true
        case "--open-settings":
            opts.openSettings = true
        case "--dry-run":
            opts.dryRun = true
        case "--json":
            opts.jsonOutput = true
        case "--no-qr":
            opts.noQR = true
        case "--no-safety-guard":
            opts.safetyGuard = false
        case "-p", "--port":
            i += 1
            if i < args.count, let v = UInt16(args[i]) { opts.port = v }
        case "--web-root":
            i += 1
            if i < args.count { opts.webRoot = args[i] }
        case "--from":
            i += 1
            if i < args.count { opts.calibrateFrom = args[i] }
        case "--name":
            i += 1
            if i < args.count { opts.calibrateName = args[i] }
        case "--out":
            i += 1
            if i < args.count { opts.calibrateOut = args[i] }
        case "--profile":
            i += 1
            if i < args.count { opts.profileArg = args[i] }
        case "--layout":
            i += 1
            if i < args.count { opts.layoutArg = args[i].lowercased() }
        case "--text":
            i += 1
            if i < args.count { opts.text = args[i] }
        case "--file":
            i += 1
            if i < args.count { opts.filePath = args[i] }
        case "--wpm":
            i += 1
            if i < args.count, let v = Double(args[i]) { opts.wpm = v }
        case "--delay":
            i += 1
            if i < args.count, let v = Double(args[i]) { opts.delaySeconds = max(0, v) }
        case "--typo-rate":
            i += 1
            if i < args.count, let v = Double(args[i]) { opts.typoRate = max(0, min(1, v)) }
        case "--rollover":
            i += 1
            if i < args.count, let v = Double(args[i]) { opts.rolloverRate = max(0, min(1, v)) }
        case "--think":
            i += 1
            if i < args.count, let v = Double(args[i]) { opts.thinkFactor = max(0, min(3, v)) }
        case "--seed":
            i += 1
            if i < args.count, let v = UInt64(args[i]) { opts.seed = v }
        default:
            fputs("Unknown argument: \(arg)\n", stderr)
            opts.showHelp = true
        }
        i += 1
    }
    return opts
}

func resolveLayout(_ raw: String) -> KeyboardLayoutKind {
    if raw == "auto" {
        return InputSourceDetector.detectLayout()
    }
    guard let explicit = KeyboardLayoutKind(rawValue: raw) else {
        fputs("Invalid --layout '\(raw)'. Supported: auto, us, tr-q, uk, de\n", stderr)
        exit(1)
    }
    return explicit
}

func resolveProfile(_ raw: String?) -> TypingProfile {
    if let arg = raw {
        do {
            return try ProfileStore.load(namedOrPath: arg)
        } catch {
            fputs("Error: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }
    return ProfileStore.loadDefaultProfile()
}

func resolveInputText(_ opts: CLIOptions) throws -> String {
    if let text = opts.text { return text }
    if let path = opts.filePath {
        return try String(contentsOfFile: path, encoding: .utf8)
    }
    if isatty(STDIN_FILENO) == 0 {
        let data = FileHandle.standardInput.readDataToEndOfFile()
        if let str = String(data: data, encoding: .utf8), !str.isEmpty {
            return str
        }
    }
    return ""
}

func pad(_ s: String, _ w: Int) -> String {
    s.count >= w ? s : s + String(repeating: " ", count: w - s.count)
}

func formatStats(_ stats: ScheduleStats) -> String {
    let rolloverPct = stats.totalKeystrokes > 0
        ? (Double(stats.rolloverCount) / Double(stats.totalKeystrokes)) * 100.0
        : 0.0
    let c = stats.cadence
    return """
    --- Schedule Summary ---
    Profile          : \(stats.profileName)
    Layout           : \(stats.layout)
    Events           : \(stats.totalEvents) (\(stats.totalKeystrokes) keystrokes)
    Duration         : \(String(format: "%.2fs", stats.durationMs / 1000.0)) (\(String(format: "%.1f WPM", stats.effectiveWPM)))
    Mean Dwell / IKI : \(String(format: "%.1f ms", stats.meanDwellMs)) / \(String(format: "%.1f ms", stats.meanIKIMs))
    Rollover         : \(stats.rolloverCount) (\(String(format: "%.1f%%", rolloverPct)))
    Typos / Pauses   : \(stats.typoCount) corrections / \(stats.thinkPauseCount) thinking pauses

    --- Cadence Telemetry ---
    Overall Score    : \(String(format: "%.2f", c.overallScore)) (\(c.rating))
    Dwell Variance   : \(String(format: "%.2f", c.dwellVarianceScore)) (CV \(String(format: "%.3f", c.dwellCV)))
    Flight Fit       : \(String(format: "%.2f", c.flightFitScore)) (CV \(String(format: "%.3f", c.ikiCV)))
    Timing Entropy   : \(String(format: "%.2f", c.timingEntropyScore))
    Correction Ratio : \(String(format: "%.2f", c.correctionRatioScore))
    Burst Regularity : \(String(format: "%.2f", c.burstRegularityScore))
    Rollover Score   : \(String(format: "%.2f", c.rolloverScore))
    """
}

func runMain() {
    let opts = parseArgs(CommandLine.arguments)

    if opts.showVersion {
        print("humantyper \(appVersion)")
        exit(0)
    }
    if opts.showHelp {
        printUsage()
        exit(0)
    }
    if opts.openSettings {
        EventDispatcher.openAccessibilitySettings()
        print("Opened macOS Privacy & Security → Accessibility settings.")
        exit(0)
    }

    if opts.subcommand == "profiles" {
        let profiles = ProfileStore.listAll()
        print("\(pad("NAME", 16))  \(pad("TYPE", 9))  \(pad("WPM", 6))  \(pad("DWELL", 8))  \(pad("ROLLOVER", 9))  BIGRAMS")
        print(String(repeating: "-", count: 64))
        for p in profiles {
            let kind = (p.isBuiltin ?? false) ? "built-in" : "custom"
            print("\(pad(p.name, 16))  \(pad(kind, 9))  \(pad(String(format: "%.0f", p.estimatedWPM), 6))  \(pad(String(format: "%.0fms", p.medianDwellMs), 8))  \(pad(String(format: "%.0f%%", p.rolloverRate * 100), 9))  \(p.bigramMedianIKIMs.count)")
        }
        print("\nCustom profiles directory: \(ProfileStore.profilesDirectory.path)")
        exit(0)
    }

    if opts.subcommand == "calibrate" {
        if let src = opts.calibrateFrom {
            do {
                let profile = try ProfileCalibrator.extract(fromJSONLPath: src, name: opts.calibrateName)
                let savedURL = try ProfileStore.save(profile, to: opts.calibrateOut)
                print("Saved personal profile to: \(savedURL.path)")
                print("  Keystrokes : \(profile.keystrokeCount)")
                print("  Speed      : \(String(format: "%.1f WPM", profile.estimatedWPM))")
                print("  Dwell med  : \(String(format: "%.1f ms", profile.medianDwellMs)) (sigma \(profile.dwellSigma))")
                print("  IKI med    : \(String(format: "%.1f ms", profile.medianIKIMs)) (sigma \(profile.ikiSigma))")
                print("  Rollover   : \(String(format: "%.1f%%", profile.rolloverRate * 100.0))")
                print("  Bigrams    : \(profile.bigramMedianIKIMs.count)")
                exit(0)
            } catch {
                fputs("Calibration failed: \(error.localizedDescription)\n", stderr)
                exit(1)
            }
        } else {
            print("Launching HumanTyper Web Studio — open the 'Calibrate' tab in your browser:")
            let explicitLayout = opts.layoutArg == "auto" ? nil : resolveLayout(opts.layoutArg)
            let server = try! HumanTyperServer(port: opts.port, defaultLayout: explicitLayout, showQR: !opts.noQR)
            server.start()
            return
        }
    }

    func resolveWebRootOption() -> URL? {
        guard let raw = opts.webRoot else { return nil }
        let expanded = (raw as NSString).expandingTildeInPath
        let url = URL(fileURLWithPath: expanded)
        guard let resolved = HumanTyperServer.resolveWebRoot(url) else {
            fputs("Invalid --web-root '\(raw)': directory does not exist.\n", stderr)
            exit(1)
        }
        return resolved
    }

    func startStudioServer() -> Never {
        let explicitLayout = opts.layoutArg == "auto" ? nil : resolveLayout(opts.layoutArg)
        let profile = resolveProfile(opts.profileArg)
        let explicitWebRoot = resolveWebRootOption()
        do {
            let server = try HumanTyperServer(
                port: opts.port,
                defaultLayout: explicitLayout,
                defaultProfile: profile,
                showQR: !opts.noQR,
                webRoot: explicitWebRoot
            )
            server.start()
        } catch {
            fputs("Failed to start server: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
        exit(0)
    }

    if opts.subcommand == "serve" || (CommandLine.arguments.count == 1 && isatty(STDIN_FILENO) != 0) {
        startStudioServer()
    }

    let text: String
    do {
        text = try resolveInputText(opts)
    } catch {
        fputs("Failed to read input: \(error.localizedDescription)\n", stderr)
        exit(1)
    }

    if text.isEmpty && CommandLine.arguments.count == 1 {
        startStudioServer()
    }

    guard !text.isEmpty else {
        printUsage()
        exit(1)
    }

    let layout = resolveLayout(opts.layoutArg)
    let profile = resolveProfile(opts.profileArg)
    let config = TypingConfig(
        targetWPM: opts.wpm,
        rolloverRate: opts.rolloverRate,
        typoRate: opts.typoRate,
        layout: layout,
        thinkFactor: opts.thinkFactor,
        profile: profile,
        seed: opts.seed
    )

    let schedule = TypingScheduler(config: config).generate(for: text)

    if opts.dryRun {
        if opts.jsonOutput {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            if let data = try? encoder.encode(schedule.stats), let json = String(data: data, encoding: .utf8) {
                print(json)
            }
            exit(0)
        }

        print("\(pad("t (ms)", 9))  \(pad("event", 13))  \(pad("keycode", 7))  \(pad("flags", 10))  label")
        print(String(repeating: "-", count: 55))
        for ev in schedule.events {
            let tStr = String(format: "%9.1f", ev.timestampMs)
            let codeStr = String(format: "0x%02X   ", ev.keyCode)
            var fParts: [String] = []
            if ev.flags.contains(.maskShift) { fParts.append("SHIFT") }
            if ev.flags.contains(.maskAlternate) { fParts.append("OPT") }
            let flagStr = fParts.isEmpty ? "-" : fParts.joined(separator: "+")
            print("\(tStr)  \(pad(ev.kind.rawValue, 13))  \(codeStr)  \(pad(flagStr, 10))  \(ev.label)")
        }
        print("")
        print(formatStats(schedule.stats))
        exit(0)
    }

    if opts.delaySeconds > 0 {
        fputs("Focus target input field — typing starts in \(String(format: "%.1fs", opts.delaySeconds)) (press Esc or switch app to abort)...\n", stderr)
        Thread.sleep(forTimeInterval: opts.delaySeconds)
    }

    let dispatcher = EventDispatcher()
    let guardObj = opts.safetyGuard ? SafetyGuard(stopOnEscape: true, stopOnAppSwitch: true) : nil
    do {
        try dispatcher.dispatch(schedule, safetyGuard: guardObj)
        fputs("\nDone.\n\(formatStats(schedule.stats))\n", stderr)
    } catch {
        fputs("\n\(error)\n", stderr)
        exit(1)
    }
}

runMain()
