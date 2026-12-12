import Foundation

/// Empirical or preset human typing cadence profile.
public struct TypingProfile: Codable, Sendable, Equatable {
    public var name: String
    public var description: String?
    public var createdAt: String?
    public var keystrokeCount: Int
    public var medianDwellMs: Double
    public var dwellSigma: Double
    public var medianIKIMs: Double
    public var ikiSigma: Double
    public var estimatedWPM: Double
    public var rolloverRate: Double
    public var typoRate: Double
    public var thinkFactor: Double
    public var bigramMedianIKIMs: [String: Double]
    public var isBuiltin: Bool?

    public init(
        name: String,
        description: String? = nil,
        createdAt: String? = nil,
        keystrokeCount: Int,
        medianDwellMs: Double,
        dwellSigma: Double,
        medianIKIMs: Double,
        ikiSigma: Double,
        estimatedWPM: Double,
        rolloverRate: Double,
        typoRate: Double = 0.03,
        thinkFactor: Double = 1.0,
        bigramMedianIKIMs: [String: Double] = [:],
        isBuiltin: Bool? = nil
    ) {
        self.name = name
        self.description = description
        self.createdAt = createdAt
        self.keystrokeCount = keystrokeCount
        self.medianDwellMs = medianDwellMs
        self.dwellSigma = dwellSigma
        self.medianIKIMs = medianIKIMs
        self.ikiSigma = ikiSigma
        self.estimatedWPM = estimatedWPM
        self.rolloverRate = rolloverRate
        self.typoRate = typoRate
        self.thinkFactor = thinkFactor
        self.bigramMedianIKIMs = bigramMedianIKIMs
        self.isBuiltin = isBuiltin
    }
}

/// Ready-to-use HCI profiles derived from published keystroke-dynamics clusters (Dhakal et al., CHI 2018).
public enum BuiltinProfiles {
    public static let developer = TypingProfile(
        name: "developer",
        description: "Balanced touch-typing cadence (~68 WPM) with code-block pauses and occasional delayed corrections.",
        keystrokeCount: 0,
        medianDwellMs: 84.0,
        dwellSigma: 0.20,
        medianIKIMs: 176.0,
        ikiSigma: 0.34,
        estimatedWPM: 68.0,
        rolloverRate: 0.28,
        typoRate: 0.035,
        thinkFactor: 1.15,
        bigramMedianIKIMs: [
            "th": 132, "he": 135, "in": 138, "er": 144, "re": 146,
            "co": 148, "on": 142, "st": 152, "et": 149, "rn": 155,
            "de": 168, "ed": 172, "li": 145, "al": 148, "ar": 150
        ],
        isBuiltin: true
    )

    public static let casual = TypingProfile(
        name: "casual",
        description: "Relaxed everyday cadence (~48 WPM) with modest rollover and natural sentence pauses.",
        keystrokeCount: 0,
        medianDwellMs: 92.0,
        dwellSigma: 0.22,
        medianIKIMs: 250.0,
        ikiSigma: 0.42,
        estimatedWPM: 48.0,
        rolloverRate: 0.12,
        typoRate: 0.03,
        thinkFactor: 1.2,
        bigramMedianIKIMs: [
            "th": 185, "he": 192, "in": 200, "er": 210, "an": 198,
            "on": 205, "to": 196, "en": 212
        ],
        isBuiltin: true
    )

    public static let fastTouch = TypingProfile(
        name: "fast-touch",
        description: "Skilled touch typist (~94 WPM) with frequent alternating-hand rollover and crisp dwell.",
        keystrokeCount: 0,
        medianDwellMs: 74.0,
        dwellSigma: 0.18,
        medianIKIMs: 128.0,
        ikiSigma: 0.28,
        estimatedWPM: 94.0,
        rolloverRate: 0.46,
        typoRate: 0.025,
        thinkFactor: 0.75,
        bigramMedianIKIMs: [
            "th": 92, "he": 95, "in": 98, "er": 104, "an": 99,
            "re": 106, "on": 101, "st": 110, "en": 105, "co": 108
        ],
        isBuiltin: true
    )

    public static let huntAndPeck = TypingProfile(
        name: "hunt-and-peck",
        description: "Deliberate two-to-four-finger cadence (~32 WPM) with virtually no rollover and higher IKI variance.",
        keystrokeCount: 0,
        medianDwellMs: 104.0,
        dwellSigma: 0.24,
        medianIKIMs: 375.0,
        ikiSigma: 0.48,
        estimatedWPM: 32.0,
        rolloverRate: 0.02,
        typoRate: 0.02,
        thinkFactor: 1.35,
        bigramMedianIKIMs: [:],
        isBuiltin: true
    )

    public static let relaxedDev = TypingProfile(
        name: "relaxed-dev",
        description: "Empirically measured developer cadence (real session, 1,015 keystrokes, 80 bigrams, ~48 WPM).",
        keystrokeCount: 1015,
        medianDwellMs: 88.6,
        dwellSigma: 0.32,
        medianIKIMs: 249.0,
        ikiSigma: 0.55,
        estimatedWPM: 48.2,
        rolloverRate: 0.089,
        typoRate: 0.035,
        thinkFactor: 1.0,
        bigramMedianIKIMs: [
            " (": 726.9, " =": 517.7, " d": 395.9, " o": 593.5, " p": 408.4,
            " s": 261.1, "(\"": 605.1, "()": 182.8, "(r": 651.2, ", ": 312.0,
            ".b": 478.9, ".c": 488.0, ".g": 418.3, ".i": 403.8, ".r": 582.1,
            ".s": 448.2, ".t": 434.0, "00": 183.9, "= ": 237.6, "=>": 403.2,
            "> ": 463.9, "ac": 241.8, "ar": 156.1, "at": 170.0, "aw": 169.9,
            "bo": 150.9, "ce": 146.1, "cl": 154.8, "co": 137.5, "cr": 227.9,
            "d ": 159.3, "d.": 206.6, "de": 214.5, "dy": 278.0, "ec": 245.1,
            "el": 167.9, "er": 95.9, "es": 254.4, "et": 132.7, "ew": 330.9,
            "ex": 248.3, "ge": 184.6, "he": 146.0, "hm": 231.6, "id": 195.8,
            "in": 171.2, "it": 396.7, "iv": 566.7, "js": 138.7, "ke": 193.7,
            "li": 186.3, "ll": 141.2, "m.": 242.4, "ma": 156.1, "n(": 842.1,
            "nc": 142.7, "ne": 111.3, "ns": 59.5, "od": 528.4, "ol": 199.0,
            "on": 167.8, "pa": 117.8, "pe": 491.5, "pm": 200.2, "ra": 163.8,
            "re": 108.2, "rs": 324.0, "se": 162.9, "sk": 516.3, "so": 95.0,
            "st": 120.0, "t ": 140.3, "t(": 779.3, "te": 296.7, "th": 194.6,
            "to": 169.8, "ut": 151.9, "v1": 537.2, "ve": 172.3, "w ": 689.7
        ],
        isBuiltin: true
    )

    public static let all: [TypingProfile] = [developer, relaxedDev, casual, fastTouch, huntAndPeck]

    public static func named(_ name: String) -> TypingProfile? {
        let lowered = name.lowercased()
        return all.first { $0.name == lowered }
    }
}

/// Manages custom user profiles stored under `~/.config/humantyper/profiles/`.
public enum ProfileStore {
    public static var configDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/humantyper", isDirectory: true)
    }

    public static var profilesDirectory: URL {
        configDirectory.appendingPathComponent("profiles", isDirectory: true)
    }

    public static func sanitizeName(_ raw: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let cleaned = raw
            .lowercased()
            .unicodeScalars
            .map { allowed.contains($0) ? Character($0) : "-" }
        let collapsed = String(cleaned).trimmingCharacters(in: CharacterSet(charactersIn: "-_"))
        return collapsed.isEmpty ? "personal" : collapsed
    }

    public static func fileURL(for name: String) -> URL {
        profilesDirectory.appendingPathComponent("\(sanitizeName(name)).json")
    }

    public static func listCustomProfiles() -> [TypingProfile] {
        let fm = FileManager.default
        guard let urls = try? fm.contentsOfDirectory(
            at: profilesDirectory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        let decoder = JSONDecoder()
        return urls
            .filter { $0.pathExtension.lowercased() == "json" }
            .compactMap { url -> TypingProfile? in
                guard let data = try? Data(contentsOf: url),
                      var profile = try? decoder.decode(TypingProfile.self, from: data) else {
                    return nil
                }
                profile.isBuiltin = false
                return profile
            }
            .sorted { $0.name < $1.name }
    }

    public static func listAll() -> [TypingProfile] {
        let custom = listCustomProfiles()
        let customNames = Set(custom.map(\.name))
        let builtins = BuiltinProfiles.all.filter { !customNames.contains($0.name) }
        return custom + builtins
    }

    public static func load(namedOrPath: String) throws -> TypingProfile {
        let fm = FileManager.default
        if fm.fileExists(atPath: namedOrPath) {
            let data = try Data(contentsOf: URL(fileURLWithPath: namedOrPath))
            return try JSONDecoder().decode(TypingProfile.self, from: data)
        }
        let customURL = fileURL(for: namedOrPath)
        if fm.fileExists(atPath: customURL.path) {
            let data = try Data(contentsOf: customURL)
            var p = try JSONDecoder().decode(TypingProfile.self, from: data)
            p.isBuiltin = false
            return p
        }
        if let builtin = BuiltinProfiles.named(namedOrPath) {
            return builtin
        }
        throw NSError(
            domain: "HumanTyper.ProfileStore",
            code: 404,
            userInfo: [NSLocalizedDescriptionKey: "Profile not found: '\(namedOrPath)'"]
        )
    }

    public static func loadDefaultProfile() -> TypingProfile {
        if let personal = try? load(namedOrPath: "personal") {
            return personal
        }
        if let firstCustom = listCustomProfiles().first {
            return firstCustom
        }
        return BuiltinProfiles.developer
    }

    @discardableResult
    public static func save(_ profile: TypingProfile, to explicitPath: String? = nil) throws -> URL {
        var copy = profile
        copy.name = sanitizeName(profile.name)
        copy.isBuiltin = false
        if copy.createdAt == nil {
            copy.createdAt = ISO8601DateFormatter().string(from: Date())
        }

        let targetURL = explicitPath.map { URL(fileURLWithPath: $0) } ?? fileURL(for: copy.name)
        try FileManager.default.createDirectory(at: targetURL.deletingLastPathComponent(), withIntermediateDirectories: true)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(copy)
        try data.write(to: targetURL)
        return targetURL
    }

    public static func delete(named name: String) throws {
        let url = fileURL(for: name)
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw NSError(
                domain: "HumanTyper.ProfileStore",
                code: 404,
                userInfo: [NSLocalizedDescriptionKey: "Custom profile '\(name)' not found."]
            )
        }
        try FileManager.default.removeItem(at: url)
    }
}

/// Raw keystroke event captured from the Web Calibration Studio or generic JSONL logs.
public struct CalibrationKeyEvent: Codable, Sendable {
    public let type: String       // "down" | "up"
    public let key: String        // e.g. "a", "Backspace", " "
    public let code: String       // physical key code e.g. "KeyA", "Space"
    public let tsMs: Double       // high-resolution monotonic timestamp in ms

    public init(type: String, key: String, code: String, tsMs: Double) {
        self.type = type
        self.key = key
        self.code = code
        self.tsMs = tsMs
    }
}

public enum ProfileCalibrator {
    /// Builds a personal `TypingProfile` from browser `keydown`/`keyup` samples.
    public static func extract(
        fromWebSamples samples: [CalibrationKeyEvent],
        name: String = "personal",
        description: String? = nil
    ) -> TypingProfile {
        let ordered = samples.sorted { $0.tsMs < $1.tsMs }

        var activeDownMs: [String: Double] = [:]
        var dwellSamples: [Double] = []
        var ikiSamples: [Double] = []
        var bigramSamples: [String: [Double]] = [:]

        var prevDownMs: Double? = nil
        var prevCode: String? = nil
        var prevChar: String? = nil
        var prevUpMs: Double? = nil

        var rolloverEligible = 0
        var rolloverObserved = 0
        var backspaceCount = 0
        var totalKeystrokes = 0

        for ev in ordered {
            let isDown = (ev.type == "down" || ev.type == "keydown")
            let isUp = (ev.type == "up" || ev.type == "keyup")
            let ignoredKeys: Set<String> = ["Shift", "Control", "Alt", "Meta", "CapsLock", "Dead"]
            if ignoredKeys.contains(ev.key) { continue }

            if isDown {
                // Ignore auto-repeat if key is already held
                if activeDownMs[ev.code] != nil { continue }
                totalKeystrokes += 1
                if ev.key == "Backspace" { backspaceCount += 1 }
                activeDownMs[ev.code] = ev.tsMs

                if let pDown = prevDownMs, ev.tsMs > pDown {
                    let ikiMs = ev.tsMs - pDown
                    if ikiMs >= 25.0 && ikiMs <= 1200.0 {
                        ikiSamples.append(ikiMs)

                        if let pCode = prevCode, pCode != ev.code {
                            rolloverEligible += 1
                            if activeDownMs[pCode] != nil || (prevUpMs != nil && ev.tsMs < prevUpMs!) {
                                rolloverObserved += 1
                            }
                        }

                        if let pChar = prevChar, pChar.count == 1, ev.key.count == 1 {
                            let bigram = (pChar + ev.key).lowercased()
                            bigramSamples[bigram, default: []].append(ikiMs)
                        }
                    }
                }

                prevDownMs = ev.tsMs
                prevCode = ev.code
                prevChar = (ev.key.count == 1) ? ev.key : nil
            } else if isUp {
                if let downMs = activeDownMs.removeValue(forKey: ev.code), ev.tsMs > downMs {
                    let dwellMs = ev.tsMs - downMs
                    if dwellMs >= 20.0 && dwellMs <= 350.0 {
                        dwellSamples.append(dwellMs)
                    }
                }
                if ev.code == prevCode {
                    prevUpMs = ev.tsMs
                }
            }
        }

        let (medDwell, rawDwellSig) = logNormalStats(dwellSamples, fallbackMedian: 85.0, fallbackSigma: 0.20)
        let (medIKI, rawIKISig) = logNormalStats(ikiSamples, fallbackMedian: 180.0, fallbackSigma: 0.32)
        let estWPM = medIKI > 0 ? (60_000.0 / (medIKI * 5.0)) : 68.0
        let rollover = rolloverEligible > 0 ? Double(rolloverObserved) / Double(rolloverEligible) : 0.22
        let empiricalTypo = totalKeystrokes > 20
            ? min(max(Double(backspaceCount) / Double(totalKeystrokes) * 0.7, 0.01), 0.08)
            : 0.03

        var bigramMedians: [String: Double] = [:]
        for (bg, vals) in bigramSamples where vals.count >= 2 {
            let sorted = vals.sorted()
            bigramMedians[bg] = round(sorted[sorted.count / 2] * 10.0) / 10.0
        }

        return TypingProfile(
            name: ProfileStore.sanitizeName(name),
            description: description ?? "Calibrated via Web Studio (\(totalKeystrokes) keystrokes)",
            createdAt: ISO8601DateFormatter().string(from: Date()),
            keystrokeCount: totalKeystrokes,
            medianDwellMs: round(medDwell * 10.0) / 10.0,
            dwellSigma: round(min(max(rawDwellSig, 0.14), 0.32) * 1000.0) / 1000.0,
            medianIKIMs: round(medIKI * 10.0) / 10.0,
            ikiSigma: round(min(max(rawIKISig, 0.16), 0.55) * 1000.0) / 1000.0,
            estimatedWPM: round(estWPM * 10.0) / 10.0,
            rolloverRate: round(min(max(rollover, 0.0), 0.75) * 1000.0) / 1000.0,
            typoRate: round(empiricalTypo * 1000.0) / 1000.0,
            thinkFactor: 1.0,
            bigramMedianIKIMs: bigramMedians,
            isBuiltin: false
        )
    }

    /// Imports a generic keystroke JSONL log (array of lines with `{type, key, code, tsMs}`).
    public static func extract(fromJSONLPath path: String, name: String = "personal") throws -> TypingProfile {
        let content = try String(contentsOfFile: path, encoding: .utf8)
        let decoder = JSONDecoder()
        var samples: [CalibrationKeyEvent] = []

        for lineSub in content.split(separator: "\n") {
            guard let data = lineSub.data(using: .utf8) else { continue }
            if let ev = try? decoder.decode(CalibrationKeyEvent.self, from: data) {
                samples.append(ev)
            }
        }

        guard samples.count >= 10 else {
            throw NSError(
                domain: "HumanTyper.Calibrator",
                code: 400,
                userInfo: [NSLocalizedDescriptionKey: "Not enough valid keystroke events found in \(path). Expected JSONL with {type, key, code, tsMs}."]
            )
        }
        return extract(fromWebSamples: samples, name: name, description: "Imported from keystroke log (\(samples.count) events)")
    }

    private static func logNormalStats(_ samples: [Double], fallbackMedian: Double, fallbackSigma: Double) -> (Double, Double) {
        guard samples.count >= 5 else { return (fallbackMedian, fallbackSigma) }
        let sorted = samples.sorted()
        let median = sorted[sorted.count / 2]
        let logs = sorted.map { log(max($0, 1.0)) }
        let meanLog = logs.reduce(0, +) / Double(logs.count)
        let variance = logs.reduce(0.0) { $0 + ($1 - meanLog) * ($1 - meanLog) } / Double(logs.count)
        return (median, sqrt(variance))
    }
}
