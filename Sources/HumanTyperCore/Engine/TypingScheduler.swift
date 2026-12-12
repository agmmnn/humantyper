import CoreGraphics
import Foundation

/// SplitMix64 PRNG supporting deterministic seeding for tests and reproducible schedules.
public struct SplitMix64: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        self.state = seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9e3779b97f4a7c15
        var z = state
        z = (z ^ (z >> 30)) &* 0xbf58476d1ce4e5b9
        z = (z ^ (z >> 27)) &* 0x94d049bb133111eb
        return z ^ (z >> 31)
    }

    public mutating func nextUnit() -> Double {
        Double(next() >> 11) * (1.0 / Double(1 << 53))
    }

    /// Standard normal N(0, 1) via Box-Muller transform.
    public mutating func nextGaussian() -> Double {
        let u1 = max(nextUnit(), 1e-12)
        let u2 = nextUnit()
        return sqrt(-2.0 * log(u1)) * cos(2.0 * .pi * u2)
    }

    /// Log-normal sample with desired median and log-space sigma, clamped to [minVal, maxVal].
    public mutating func nextLogNormal(median: Double, sigma: Double, min minVal: Double, max maxVal: Double) -> Double {
        let raw = median * exp(sigma * nextGaussian())
        return Swift.min(Swift.max(raw, minVal), maxVal)
    }
}

public enum ScheduledEventKind: String, Codable, Sendable {
    case keyDown
    case keyUp
    case flagsChanged
}

public struct ScheduledKeyEvent: Sendable {
    public let sequenceId: Int
    public let timestampMs: Double
    public let kind: ScheduledEventKind
    public let keyCode: CGKeyCode
    public let flags: CGEventFlags
    public let label: String
    public let unicodeString: String?
}

public struct TypingConfig: Sendable {
    /// Target average speed in WPM (nil uses profile speed or 68 WPM).
    public var targetWPM: Double?
    /// Probability of alternating-hand rollover (nil uses profile or 0.28).
    public var rolloverRate: Double?
    /// Probability of a realistic typo + correction on lowercase letters (nil uses profile or 0.03).
    public var typoRate: Double?
    /// Keyboard layout for virtual keycodes & neighbor-key geometry.
    public var layout: KeyboardLayoutKind
    /// Multiplier for natural human thinking pauses at logical boundaries (nil uses profile or 1.0).
    public var thinkFactor: Double?
    /// Optional profile (built-in or personal calibrated profile).
    public var profile: TypingProfile?
    /// Optional deterministic seed.
    public var seed: UInt64?

    public init(
        targetWPM: Double? = nil,
        rolloverRate: Double? = nil,
        typoRate: Double? = nil,
        layout: KeyboardLayoutKind = .us,
        thinkFactor: Double? = nil,
        profile: TypingProfile? = nil,
        seed: UInt64? = nil
    ) {
        self.targetWPM = targetWPM
        self.rolloverRate = rolloverRate
        self.typoRate = typoRate
        self.layout = layout
        self.thinkFactor = thinkFactor
        self.profile = profile
        self.seed = seed
    }
}

public struct ScheduleStats: Codable, Sendable {
    public let totalEvents: Int
    public let totalKeystrokes: Int
    public let durationMs: Double
    public let effectiveWPM: Double
    public let meanDwellMs: Double
    public let meanIKIMs: Double
    public let rolloverCount: Int
    public let typoCount: Int
    public let thinkPauseCount: Int
    public let profileName: String
    public let layout: String
    public let cadence: CadenceReport
}

public struct TypingSchedule: Sendable {
    public let events: [ScheduledKeyEvent]
    public let stats: ScheduleStats
}

public final class TypingScheduler {
    private let config: TypingConfig
    private var rng: SplitMix64
    private var seqCounter = 0

    public init(config: TypingConfig) {
        self.config = config
        let actualSeed = config.seed ?? UInt64.random(in: 1...UInt64.max)
        self.rng = SplitMix64(seed: actualSeed)
    }

    public func generate(for text: String) -> TypingSchedule {
        var events: [ScheduledKeyEvent] = []
        let chars = Array(text)
        let profile = config.profile
        let profileName = profile?.name ?? "parametric"

        guard !chars.isEmpty else {
            let emptyCadence = CadenceAnalyzer.analyze(dwells: [], ikis: [], rolloverCount: 0, typoCount: 0, keystrokeCount: 0)
            return TypingSchedule(
                events: [],
                stats: ScheduleStats(
                    totalEvents: 0, totalKeystrokes: 0, durationMs: 0,
                    effectiveWPM: 0, meanDwellMs: 0, meanIKIMs: 0,
                    rolloverCount: 0, typoCount: 0, thinkPauseCount: 0,
                    profileName: profileName, layout: config.layout.rawValue,
                    cadence: emptyCadence
                )
            )
        }

        let effectiveTargetWPM = config.targetWPM ?? profile?.estimatedWPM ?? 68.0
        let baseIKI = 60_000.0 / (max(effectiveTargetWPM, 15.0) * 5.0)

        let profileScale: Double
        if let p = profile, p.medianIKIMs > 0 {
            profileScale = baseIKI / p.medianIKIMs
        } else {
            profileScale = 1.0
        }

        let baseDwell: Double = {
            if let p = profile {
                return min(max(p.medianDwellMs * (0.75 + 0.25 * profileScale), 58.0), 112.0)
            }
            return min(max(baseIKI * 0.50, 58.0), 102.0)
        }()
        let dwellSigma = min(max(profile?.dwellSigma ?? 0.20, 0.15), 0.23)
        let ikiSigma = min(max(profile?.ikiSigma ?? 0.30, 0.18), 0.52)
        let effectiveRolloverRate = config.rolloverRate ?? profile?.rolloverRate ?? 0.28
        let effectiveTypoRate = config.typoRate ?? profile?.typoRate ?? 0.03
        let effectiveThink = max(0.0, config.thinkFactor ?? profile?.thinkFactor ?? 1.0)

        var currentTimeMs: Double = 0.0
        var lastKeyDownMs: Double? = nil
        var lastKeyUpMs: Double? = nil
        var prevChar: Character? = nil
        var prevSpec: KeySpec? = nil

        var shiftHeld = false
        var activeShiftCode: CGKeyCode = SpecialKey.leftShift
        var optionHeld = false
        var activeOptionCode: CGKeyCode = SpecialKey.rightOption

        // AR(1) tempo drift
        var drift: Double = 0.0

        var dwellSamples: [Double] = []
        var ikiSamples: [Double] = []
        var rolloverCount = 0
        var typoCount = 0
        var thinkPauseCount = 0
        var keystrokeCount = 0
        var charsSinceLastThink = 0
        var recentTail = ""

        let bsSpec = KeySpec(keyCode: SpecialKey.backspace, needsShift: false, hand: .right, finger: .rightPinky, row: 0, col: 13)

        func nextSeq() -> Int {
            defer { seqCounter += 1 }
            return seqCounter
        }

        func currentModifierFlags() -> CGEventFlags {
            var f: CGEventFlags = []
            if shiftHeld { f.insert(.maskShift) }
            if optionHeld { f.insert(.maskAlternate) }
            return f
        }

        func setShift(_ wantShift: Bool, forKeySpec spec: KeySpec?, at timeMs: inout Double) {
            guard wantShift != shiftHeld else { return }
            if wantShift {
                let shiftCode: CGKeyCode = (spec?.hand == .left) ? SpecialKey.rightShift : SpecialKey.leftShift
                activeShiftCode = shiftCode
                shiftHeld = true
                events.append(ScheduledKeyEvent(
                    sequenceId: nextSeq(),
                    timestampMs: timeMs,
                    kind: .flagsChanged,
                    keyCode: shiftCode,
                    flags: currentModifierFlags(),
                    label: "Shift(down)",
                    unicodeString: nil
                ))
                timeMs += rng.nextLogNormal(median: 42.0, sigma: 0.25, min: 22.0, max: 95.0)
            } else {
                let releaseDelay = rng.nextLogNormal(median: 32.0, sigma: 0.25, min: 15.0, max: 80.0)
                let releaseTime = max(timeMs, (lastKeyUpMs ?? timeMs) + releaseDelay)
                shiftHeld = false
                events.append(ScheduledKeyEvent(
                    sequenceId: nextSeq(),
                    timestampMs: releaseTime,
                    kind: .flagsChanged,
                    keyCode: activeShiftCode,
                    flags: currentModifierFlags(),
                    label: "Shift(up)",
                    unicodeString: nil
                ))
                timeMs = releaseTime + rng.nextLogNormal(median: 24.0, sigma: 0.25, min: 12.0, max: 60.0)
            }
        }

        func setOption(_ wantOption: Bool, forKeySpec spec: KeySpec?, at timeMs: inout Double) {
            guard wantOption != optionHeld else { return }
            if wantOption {
                let optCode: CGKeyCode = (spec?.hand == .right) ? SpecialKey.leftOption : SpecialKey.rightOption
                activeOptionCode = optCode
                optionHeld = true
                events.append(ScheduledKeyEvent(
                    sequenceId: nextSeq(),
                    timestampMs: timeMs,
                    kind: .flagsChanged,
                    keyCode: optCode,
                    flags: currentModifierFlags(),
                    label: "Option(down)",
                    unicodeString: nil
                ))
                timeMs += rng.nextLogNormal(median: 46.0, sigma: 0.25, min: 24.0, max: 105.0)
            } else {
                let releaseDelay = rng.nextLogNormal(median: 34.0, sigma: 0.25, min: 16.0, max: 85.0)
                let releaseTime = max(timeMs, (lastKeyUpMs ?? timeMs) + releaseDelay)
                optionHeld = false
                events.append(ScheduledKeyEvent(
                    sequenceId: nextSeq(),
                    timestampMs: releaseTime,
                    kind: .flagsChanged,
                    keyCode: activeOptionCode,
                    flags: currentModifierFlags(),
                    label: "Option(up)",
                    unicodeString: nil
                ))
                timeMs = releaseTime + rng.nextLogNormal(median: 24.0, sigma: 0.25, min: 12.0, max: 60.0)
            }
        }

        func emitSingleKey(
            char: Character,
            spec: KeySpec?,
            unicodeString: String?,
            allowRollover: Bool,
            extraPauseMs: Double = 0.0,
            ikiOverrideMs: Double? = nil
        ) {
            drift = 0.86 * drift + 0.14 * (rng.nextGaussian() * 0.14)
            drift = min(max(drift, -0.25), 0.28)
            let speedFactor = 1.0 + drift

            let wantShift = spec?.needsShift ?? false
            let wantOption = spec?.needsOption ?? false
            let modifierChanged = (wantShift != shiftHeld) || (wantOption != optionHeld)

            var targetMedianIKI = ikiOverrideMs ?? baseIKI
            if ikiOverrideMs == nil {
                if let pChar = prevChar,
                   let p = profile,
                   let empiricalBigramIKI = p.bigramMedianIKIMs[String([pChar, char]).lowercased()] {
                    targetMedianIKI = empiricalBigramIKI * profileScale
                } else {
                    var ikiMultiplier = 1.0
                    if let prev = prevSpec, let curr = spec {
                        if prev.keyCode == curr.keyCode {
                            ikiMultiplier *= 1.08
                        } else if prev.hand != curr.hand && prev.hand != .thumb && curr.hand != .thumb {
                            ikiMultiplier *= 0.82
                        } else if prev.finger == curr.finger {
                            ikiMultiplier *= 1.38
                        } else {
                            ikiMultiplier *= 1.00
                        }

                        if let pChar = prevChar {
                            let bigram = String([pChar, char]).lowercased()
                            if KeyboardLayout.fastBigrams.contains(bigram) {
                                ikiMultiplier *= 0.86
                            }
                            // Subtle hesitation on camelCase / snake_case boundary
                            if (pChar.isLowercase && char.isUppercase) || (pChar == "_" && char.isLetter) {
                                ikiMultiplier *= 1.15
                            }
                        }
                    }
                    targetMedianIKI = baseIKI * ikiMultiplier
                }
            }

            var keyDownTime: Double
            if let prevDown = lastKeyDownMs {
                let sampledIKI = rng.nextLogNormal(
                    median: targetMedianIKI * speedFactor,
                    sigma: ikiOverrideMs != nil ? 0.18 : ikiSigma,
                    min: 38.0,
                    max: max(baseIKI * 3.4, 480.0)
                ) + extraPauseMs

                keyDownTime = prevDown + sampledIKI

                if modifierChanged {
                    var modTime = max(keyDownTime, (lastKeyUpMs ?? keyDownTime) + 18.0)
                    if !wantShift && shiftHeld { setShift(false, forKeySpec: spec, at: &modTime) }
                    if !wantOption && optionHeld { setOption(false, forKeySpec: spec, at: &modTime) }
                    if wantShift && !shiftHeld { setShift(true, forKeySpec: spec, at: &modTime) }
                    if wantOption && !optionHeld { setOption(true, forKeySpec: spec, at: &modTime) }
                    keyDownTime = modTime
                } else if allowRollover,
                          let prevUp = lastKeyUpMs,
                          let prev = prevSpec,
                          let curr = spec,
                          prev.finger != curr.finger,
                          prev.keyCode != curr.keyCode,
                          extraPauseMs == 0.0 {
                    let isAlternating = (prev.hand != curr.hand) && prev.hand != .thumb && curr.hand != .thumb
                    let pRollover = isAlternating ? effectiveRolloverRate : (effectiveRolloverRate * 0.42)

                    if rng.nextUnit() < pRollover {
                        let prevDwell = prevUp - prevDown
                        let overlap = prevDwell * (0.18 + rng.nextUnit() * 0.34)
                        let rolledDown = max(prevDown + 28.0, prevUp - overlap)
                        if rolledDown < prevUp {
                            keyDownTime = rolledDown
                            rolloverCount += 1
                        }
                    } else if keyDownTime < prevUp {
                        keyDownTime = prevUp + rng.nextLogNormal(median: 24.0, sigma: 0.3, min: 8.0, max: 90.0)
                    }
                } else if let prevUp = lastKeyUpMs, keyDownTime < prevUp {
                    keyDownTime = prevUp + rng.nextLogNormal(median: 22.0, sigma: 0.3, min: 10.0, max: 80.0)
                }

                ikiSamples.append(keyDownTime - prevDown)
            } else {
                keyDownTime = currentTimeMs
                if wantShift { setShift(true, forKeySpec: spec, at: &keyDownTime) }
                if wantOption { setOption(true, forKeySpec: spec, at: &keyDownTime) }
            }

            let fingerMult = spec?.finger.dwellMultiplier ?? 1.0
            let dwell = rng.nextLogNormal(
                median: baseDwell * fingerMult * (0.94 + 0.12 * speedFactor),
                sigma: dwellSigma,
                min: 44.0,
                max: 158.0
            )
            let keyUpTime = keyDownTime + dwell
            dwellSamples.append(dwell)

            let flags = currentModifierFlags()
            let keyCode = spec?.keyCode ?? 0
            let label: String
            switch char {
            case "\n": label = "Return"
            case "\t": label = "Tab"
            case " ": label = "Space"
            case "\u{8}": label = "Backspace"
            default: label = String(char)
            }

            events.append(ScheduledKeyEvent(
                sequenceId: nextSeq(),
                timestampMs: keyDownTime,
                kind: .keyDown,
                keyCode: keyCode,
                flags: flags,
                label: label,
                unicodeString: unicodeString
            ))
            events.append(ScheduledKeyEvent(
                sequenceId: nextSeq(),
                timestampMs: keyUpTime,
                kind: .keyUp,
                keyCode: keyCode,
                flags: flags,
                label: label,
                unicodeString: unicodeString
            ))

            keystrokeCount += 1
            lastKeyDownMs = keyDownTime
            lastKeyUpMs = keyUpTime
            currentTimeMs = keyUpTime
            prevChar = char
            prevSpec = spec
        }

        func emitChar(_ c: Character, allowRollover: Bool, extraPauseMs: Double = 0.0) {
            let sp = KeyboardLayout.spec(for: c, layout: config.layout)
            let isControl = (c == "\n" || c == "\t" || c == "\u{8}")
            let uStr: String? = isControl ? nil : String(c)
            emitSingleKey(
                char: c,
                spec: sp,
                unicodeString: uStr,
                allowRollover: allowRollover && sp != nil && !isControl,
                extraPauseMs: extraPauseMs
            )
        }

        /// Real humans accelerate rapidly on consecutive Backspace presses after the initial recognition pause.
        func emitBackspaces(_ count: Int, firstPauseMs: Double) {
            for k in 0..<count {
                let pause = (k == 0) ? firstPauseMs : 0.0
                let rapidIKI: Double? = (k == 0) ? nil : min(baseIKI * 0.65, 118.0)
                emitSingleKey(
                    char: "\u{8}",
                    spec: bsSpec,
                    unicodeString: nil,
                    allowRollover: false,
                    extraPauseMs: pause,
                    ikiOverrideMs: rapidIKI
                )
            }
        }

        func recordTail(_ c: Character) {
            recentTail.append(c)
            if recentTail.count > 16 {
                recentTail.removeFirst(recentTail.count - 16)
            }
            charsSinceLastThink += 1
        }

        var idx = 0
        while idx < chars.count {
            let char = chars[idx]

            var cognitivePause: Double = 0.0
            if let pChar = prevChar {
                if pChar == "." || pChar == "!" || pChar == "?" {
                    cognitivePause += rng.nextLogNormal(median: 240.0, sigma: 0.38, min: 90.0, max: 650.0)
                } else if pChar == "," || pChar == ";" || pChar == ":" {
                    cognitivePause += rng.nextLogNormal(median: 120.0, sigma: 0.35, min: 45.0, max: 320.0)
                } else if pChar == "\n" {
                    cognitivePause += rng.nextLogNormal(median: 260.0, sigma: 0.38, min: 100.0, max: 700.0)
                }

                // Probabilistic semantic thinking pauses with cooldown
                if effectiveThink > 0 && charsSinceLastThink >= 10 {
                    var pauseTriggered = false

                    if pChar == "\n" && char != "\n" {
                        let trimmedTail = recentTail.trimmingCharacters(in: .whitespacesAndNewlines)
                        let afterBlockOpener = trimmedTail.hasSuffix("{") || trimmedTail.hasSuffix(":")
                        let afterBlankLine = recentTail.hasSuffix("\n\n")
                        let pThink = min(0.85, (afterBlockOpener || afterBlankLine ? 0.50 : 0.32) * effectiveThink)
                        if rng.nextUnit() < pThink {
                            let isDeep = rng.nextUnit() < 0.25
                            cognitivePause += isDeep
                                ? rng.nextLogNormal(median: 1950.0, sigma: 0.32, min: 1100.0, max: 3600.0)
                                : rng.nextLogNormal(median: 820.0, sigma: 0.35, min: 380.0, max: 1700.0)
                            pauseTriggered = true
                        }
                    } else if (recentTail.hasSuffix("= ") || recentTail.hasSuffix("return ") ||
                               recentTail.hasSuffix("=> ") || recentTail.hasSuffix("-> ") ||
                               pChar == "("),
                              charsSinceLastThink >= 14 {
                        let pThink = min(0.75, 0.28 * effectiveThink)
                        if rng.nextUnit() < pThink {
                            cognitivePause += rng.nextLogNormal(median: 720.0, sigma: 0.38, min: 320.0, max: 1650.0)
                            pauseTriggered = true
                        }
                    } else if (recentTail.hasSuffix(". ") || recentTail.hasSuffix("! ") || recentTail.hasSuffix("? ")),
                              charsSinceLastThink >= 16 {
                        let pThink = min(0.75, 0.34 * effectiveThink)
                        if rng.nextUnit() < pThink {
                            cognitivePause += rng.nextLogNormal(median: 980.0, sigma: 0.40, min: 420.0, max: 2400.0)
                            pauseTriggered = true
                        }
                    } else if pChar == " " && char != " " && charsSinceLastThink >= 22 {
                        let pThink = min(0.55, 0.11 * effectiveThink)
                        if rng.nextUnit() < pThink {
                            let isDeep = rng.nextUnit() < 0.18
                            cognitivePause += isDeep
                                ? rng.nextLogNormal(median: 1750.0, sigma: 0.32, min: 1050.0, max: 3100.0)
                                : rng.nextLogNormal(median: 680.0, sigma: 0.36, min: 320.0, max: 1450.0)
                            pauseTriggered = true
                        }
                    }

                    if pauseTriggered {
                        thinkPauseCount += 1
                        charsSinceLastThink = 0
                    }
                }
            }

            // Realistic human typos (transposition, delayed overshoot, immediate neighbor)
            if effectiveTypoRate > 0,
               idx > 0,
               let neighbors = KeyboardLayout.neighbors(for: char, layout: config.layout),
               !neighbors.isEmpty,
               rng.nextUnit() < effectiveTypoRate {
                let roll = rng.nextUnit()

                // 1) Letter transposition (~25%)
                if roll < 0.25,
                   idx + 1 < chars.count,
                   chars[idx + 1] != char,
                   chars[idx + 1].isLowercase,
                   KeyboardLayout.spec(for: chars[idx + 1], layout: config.layout) != nil {
                    let nextChar = chars[idx + 1]
                    typoCount += 1
                    emitChar(nextChar, allowRollover: true, extraPauseMs: cognitivePause)
                    emitChar(char, allowRollover: false)
                    let recognize = rng.nextLogNormal(median: 200.0, sigma: 0.28, min: 115.0, max: 390.0)
                    emitBackspaces(2, firstPauseMs: recognize)
                    let recover = rng.nextLogNormal(median: 85.0, sigma: 0.25, min: 35.0, max: 200.0)
                    emitChar(char, allowRollover: false, extraPauseMs: recover)
                    emitChar(nextChar, allowRollover: true)
                    recordTail(char)
                    recordTail(nextChar)
                    idx += 2
                    continue
                }

                // 2) Delayed / overshoot neighbor typo (~30%)
                let wrongChar = neighbors[Int(rng.next() % UInt64(neighbors.count))]
                if KeyboardLayout.spec(for: wrongChar, layout: config.layout) != nil {
                    if roll < 0.55, idx + 1 < chars.count, chars[idx + 1].isLetter {
                        let overshootCount = (idx + 2 < chars.count && chars[idx + 2].isLetter && rng.nextUnit() < 0.4) ? 2 : 1
                        typoCount += 1
                        emitChar(wrongChar, allowRollover: false, extraPauseMs: cognitivePause)
                        for j in 1...overshootCount {
                            emitChar(chars[idx + j], allowRollover: true)
                        }
                        let recognize = rng.nextLogNormal(median: 220.0, sigma: 0.28, min: 120.0, max: 420.0)
                        emitBackspaces(1 + overshootCount, firstPauseMs: recognize)
                        let recover = rng.nextLogNormal(median: 90.0, sigma: 0.25, min: 40.0, max: 210.0)
                        emitChar(char, allowRollover: false, extraPauseMs: recover)
                        recordTail(char)
                        for j in 1...overshootCount {
                            emitChar(chars[idx + j], allowRollover: true)
                            recordTail(chars[idx + j])
                        }
                        idx += (1 + overshootCount)
                        continue
                    }

                    // 3) Immediate neighbor typo (~45%)
                    typoCount += 1
                    emitChar(wrongChar, allowRollover: false, extraPauseMs: cognitivePause)
                    let recognize = rng.nextLogNormal(median: 185.0, sigma: 0.28, min: 105.0, max: 360.0)
                    emitBackspaces(1, firstPauseMs: recognize)
                    let recover = rng.nextLogNormal(median: 80.0, sigma: 0.25, min: 35.0, max: 190.0)
                    emitChar(char, allowRollover: false, extraPauseMs: recover)
                    recordTail(char)
                    idx += 1
                    continue
                }
            }

            emitChar(char, allowRollover: true, extraPauseMs: cognitivePause)
            recordTail(char)
            idx += 1
        }

        if shiftHeld {
            var endTime = currentTimeMs
            setShift(false, forKeySpec: nil, at: &endTime)
            currentTimeMs = endTime
        }
        if optionHeld {
            var endTime = currentTimeMs
            setOption(false, forKeySpec: nil, at: &endTime)
            currentTimeMs = endTime
        }

        let sorted = events.sorted { lhs, rhs in
            if lhs.timestampMs == rhs.timestampMs {
                return lhs.sequenceId < rhs.sequenceId
            }
            return lhs.timestampMs < rhs.timestampMs
        }

        let totalDurationMs = sorted.last?.timestampMs ?? 0.0
        let effectiveWPM = totalDurationMs > 0 ? (Double(chars.count) / 5.0) / (totalDurationMs / 60_000.0) : 0.0
        let meanDwell = dwellSamples.isEmpty ? 0.0 : dwellSamples.reduce(0, +) / Double(dwellSamples.count)
        let meanIKI = ikiSamples.isEmpty ? 0.0 : ikiSamples.reduce(0, +) / Double(ikiSamples.count)
        let cadence = CadenceAnalyzer.analyze(
            dwells: dwellSamples,
            ikis: ikiSamples,
            rolloverCount: rolloverCount,
            typoCount: typoCount,
            keystrokeCount: keystrokeCount
        )

        let stats = ScheduleStats(
            totalEvents: sorted.count,
            totalKeystrokes: keystrokeCount,
            durationMs: totalDurationMs,
            effectiveWPM: effectiveWPM,
            meanDwellMs: meanDwell,
            meanIKIMs: meanIKI,
            rolloverCount: rolloverCount,
            typoCount: typoCount,
            thinkPauseCount: thinkPauseCount,
            profileName: profileName,
            layout: config.layout.rawValue,
            cadence: cadence
        )

        return TypingSchedule(events: sorted, stats: stats)
    }
}
