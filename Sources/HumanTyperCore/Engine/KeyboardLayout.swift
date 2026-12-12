import CoreGraphics
import Foundation

public enum Hand: String, Equatable, Sendable {
    case left
    case right
    case thumb
}

public enum Finger: String, Equatable, Sendable {
    case leftPinky, leftRing, leftMiddle, leftIndex
    case rightIndex, rightMiddle, rightRing, rightPinky
    case thumb

    /// Biomechanical dwell-time multiplier per finger (thumb is crispest, pinkies slightly heavier).
    public var dwellMultiplier: Double {
        switch self {
        case .thumb: return 0.88
        case .leftIndex, .rightIndex: return 0.96
        case .leftMiddle, .rightMiddle: return 1.00
        case .leftRing, .rightRing: return 1.04
        case .leftPinky, .rightPinky: return 1.09
        }
    }
}

public enum KeyboardLayoutKind: String, CaseIterable, Codable, Sendable {
    case us = "us"
    case trQ = "tr-q"
    case uk = "uk"
    case de = "de"

    public var displayName: String {
        switch self {
        case .us: return "US QWERTY"
        case .trQ: return "Turkish Q (ISO)"
        case .uk: return "British (UK ISO)"
        case .de: return "German QWERTZ (ISO)"
        }
    }
}

public struct KeySpec: Sendable {
    public let keyCode: CGKeyCode
    public let needsShift: Bool
    public let needsOption: Bool
    public let hand: Hand
    public let finger: Finger
    public let row: Int
    public let col: Int

    public init(
        keyCode: CGKeyCode,
        needsShift: Bool,
        needsOption: Bool = false,
        hand: Hand,
        finger: Finger,
        row: Int,
        col: Int
    ) {
        self.keyCode = keyCode
        self.needsShift = needsShift
        self.needsOption = needsOption
        self.hand = hand
        self.finger = finger
        self.row = row
        self.col = col
    }
}

public enum SpecialKey {
    public static let returnKey: CGKeyCode = 0x24
    public static let tab: CGKeyCode = 0x30
    public static let space: CGKeyCode = 0x31
    public static let backspace: CGKeyCode = 0x33
    public static let escape: CGKeyCode = 0x35
    public static let leftShift: CGKeyCode = 0x38
    public static let rightShift: CGKeyCode = 0x3C
    public static let leftOption: CGKeyCode = 0x3A
    public static let rightOption: CGKeyCode = 0x3D
}

/// macOS virtual keycode maps with hand, finger, and physical row/column metadata.
public enum KeyboardLayout {
    public static let usKeyMap: [Character: KeySpec] = {
        var m: [Character: KeySpec] = [:]

        func add(
            _ lower: Character,
            _ upper: Character?,
            code: CGKeyCode,
            hand: Hand,
            finger: Finger,
            row: Int,
            col: Int
        ) {
            m[lower] = KeySpec(keyCode: code, needsShift: false, hand: hand, finger: finger, row: row, col: col)
            if let upper = upper {
                m[upper] = KeySpec(keyCode: code, needsShift: true, hand: hand, finger: finger, row: row, col: col)
            }
        }

        // Row 0: Number row
        add("`", "~", code: 0x32, hand: .left, finger: .leftPinky, row: 0, col: 0)
        add("1", "!", code: 0x12, hand: .left, finger: .leftPinky, row: 0, col: 1)
        add("2", "@", code: 0x13, hand: .left, finger: .leftRing, row: 0, col: 2)
        add("3", "#", code: 0x14, hand: .left, finger: .leftMiddle, row: 0, col: 3)
        add("4", "$", code: 0x15, hand: .left, finger: .leftIndex, row: 0, col: 4)
        add("5", "%", code: 0x17, hand: .left, finger: .leftIndex, row: 0, col: 5)
        add("6", "^", code: 0x16, hand: .right, finger: .rightIndex, row: 0, col: 6)
        add("7", "&", code: 0x1A, hand: .right, finger: .rightIndex, row: 0, col: 7)
        add("8", "*", code: 0x1C, hand: .right, finger: .rightMiddle, row: 0, col: 8)
        add("9", "(", code: 0x19, hand: .right, finger: .rightRing, row: 0, col: 9)
        add("0", ")", code: 0x1D, hand: .right, finger: .rightPinky, row: 0, col: 10)
        add("-", "_", code: 0x1B, hand: .right, finger: .rightPinky, row: 0, col: 11)
        add("=", "+", code: 0x18, hand: .right, finger: .rightPinky, row: 0, col: 12)

        // Row 1: Top alpha row (QWERTY)
        add("q", "Q", code: 0x0C, hand: .left, finger: .leftPinky, row: 1, col: 1)
        add("w", "W", code: 0x0D, hand: .left, finger: .leftRing, row: 1, col: 2)
        add("e", "E", code: 0x0E, hand: .left, finger: .leftMiddle, row: 1, col: 3)
        add("r", "R", code: 0x0F, hand: .left, finger: .leftIndex, row: 1, col: 4)
        add("t", "T", code: 0x11, hand: .left, finger: .leftIndex, row: 1, col: 5)
        add("y", "Y", code: 0x10, hand: .right, finger: .rightIndex, row: 1, col: 6)
        add("u", "U", code: 0x20, hand: .right, finger: .rightIndex, row: 1, col: 7)
        add("i", "I", code: 0x22, hand: .right, finger: .rightMiddle, row: 1, col: 8)
        add("o", "O", code: 0x1F, hand: .right, finger: .rightRing, row: 1, col: 9)
        add("p", "P", code: 0x23, hand: .right, finger: .rightPinky, row: 1, col: 10)
        add("[", "{", code: 0x21, hand: .right, finger: .rightPinky, row: 1, col: 11)
        add("]", "}", code: 0x1E, hand: .right, finger: .rightPinky, row: 1, col: 12)
        add("\\", "|", code: 0x2A, hand: .right, finger: .rightPinky, row: 1, col: 13)

        // Row 2: Home row (ASDF)
        add("a", "A", code: 0x00, hand: .left, finger: .leftPinky, row: 2, col: 1)
        add("s", "S", code: 0x01, hand: .left, finger: .leftRing, row: 2, col: 2)
        add("d", "D", code: 0x02, hand: .left, finger: .leftMiddle, row: 2, col: 3)
        add("f", "F", code: 0x03, hand: .left, finger: .leftIndex, row: 2, col: 4)
        add("g", "G", code: 0x05, hand: .left, finger: .leftIndex, row: 2, col: 5)
        add("h", "H", code: 0x04, hand: .right, finger: .rightIndex, row: 2, col: 6)
        add("j", "J", code: 0x26, hand: .right, finger: .rightIndex, row: 2, col: 7)
        add("k", "K", code: 0x28, hand: .right, finger: .rightMiddle, row: 2, col: 8)
        add("l", "L", code: 0x25, hand: .right, finger: .rightRing, row: 2, col: 9)
        add(";", ":", code: 0x29, hand: .right, finger: .rightPinky, row: 2, col: 10)
        add("'", "\"", code: 0x27, hand: .right, finger: .rightPinky, row: 2, col: 11)

        // Row 3: Bottom alpha row (ZXCV)
        add("z", "Z", code: 0x06, hand: .left, finger: .leftPinky, row: 3, col: 1)
        add("x", "X", code: 0x07, hand: .left, finger: .leftRing, row: 3, col: 2)
        add("c", "C", code: 0x08, hand: .left, finger: .leftMiddle, row: 3, col: 3)
        add("v", "V", code: 0x09, hand: .left, finger: .leftIndex, row: 3, col: 4)
        add("b", "B", code: 0x0B, hand: .left, finger: .leftIndex, row: 3, col: 5)
        add("n", "N", code: 0x2D, hand: .right, finger: .rightIndex, row: 3, col: 6)
        add("m", "M", code: 0x2E, hand: .right, finger: .rightIndex, row: 3, col: 7)
        add(",", "<", code: 0x2B, hand: .right, finger: .rightMiddle, row: 3, col: 8)
        add(".", ">", code: 0x2F, hand: .right, finger: .rightRing, row: 3, col: 9)
        add("/", "?", code: 0x2C, hand: .right, finger: .rightPinky, row: 3, col: 10)

        // Whitespace / control
        m[" "] = KeySpec(keyCode: SpecialKey.space, needsShift: false, hand: .thumb, finger: .thumb, row: 4, col: 5)
        m["\n"] = KeySpec(keyCode: SpecialKey.returnKey, needsShift: false, hand: .right, finger: .rightPinky, row: 2, col: 12)
        m["\t"] = KeySpec(keyCode: SpecialKey.tab, needsShift: false, hand: .left, finger: .leftPinky, row: 1, col: 0)

        return m
    }()

    /// macOS Turkish Q (ISO) virtual keycode map including Option-layer programming symbols.
    public static let trQKeyMap: [Character: KeySpec] = {
        var m = usKeyMap

        func set(
            _ lower: Character,
            _ upper: Character?,
            code: CGKeyCode,
            hand: Hand,
            finger: Finger,
            row: Int,
            col: Int
        ) {
            m[lower] = KeySpec(keyCode: code, needsShift: false, hand: hand, finger: finger, row: row, col: col)
            if let upper = upper {
                m[upper] = KeySpec(keyCode: code, needsShift: true, hand: hand, finger: finger, row: row, col: col)
            }
        }

        for ch: Character in ["`", "~", "@", "#", "$", "[", "{", "]", "}", "\\", "|"] {
            m.removeValue(forKey: ch)
        }

        // ISO MacBook TR-Q: `"` is 0x0A (top-left), `<`/`>` is 0x32 (next to Left Shift)
        set("\"", "é", code: 0x0A, hand: .left, finger: .leftPinky, row: 0, col: 0)
        set("<", ">", code: 0x32, hand: .left, finger: .leftPinky, row: 3, col: 0)
        set("1", "!", code: 0x12, hand: .left, finger: .leftPinky, row: 0, col: 1)
        set("2", "'", code: 0x13, hand: .left, finger: .leftRing, row: 0, col: 2)
        set("3", "^", code: 0x14, hand: .left, finger: .leftMiddle, row: 0, col: 3)
        set("4", "+", code: 0x15, hand: .left, finger: .leftIndex, row: 0, col: 4)
        set("5", "%", code: 0x17, hand: .left, finger: .leftIndex, row: 0, col: 5)
        set("6", "&", code: 0x16, hand: .right, finger: .rightIndex, row: 0, col: 6)
        set("7", "/", code: 0x1A, hand: .right, finger: .rightIndex, row: 0, col: 7)
        set("8", "(", code: 0x1C, hand: .right, finger: .rightMiddle, row: 0, col: 8)
        set("9", ")", code: 0x19, hand: .right, finger: .rightRing, row: 0, col: 9)
        set("0", "=", code: 0x1D, hand: .right, finger: .rightPinky, row: 0, col: 10)
        set("*", "?", code: 0x1B, hand: .right, finger: .rightPinky, row: 0, col: 11)
        set("-", "_", code: 0x18, hand: .right, finger: .rightPinky, row: 0, col: 12)

        // Row 1 TR-Q letters
        set("ı", "I", code: 0x22, hand: .right, finger: .rightMiddle, row: 1, col: 8)
        set("ğ", "Ğ", code: 0x21, hand: .right, finger: .rightPinky, row: 1, col: 11)
        set("ü", "Ü", code: 0x1E, hand: .right, finger: .rightPinky, row: 1, col: 12)

        // Row 2 TR-Q letters
        set("ş", "Ş", code: 0x29, hand: .right, finger: .rightPinky, row: 2, col: 10)
        set("i", "İ", code: 0x27, hand: .right, finger: .rightPinky, row: 2, col: 11)
        set(",", ";", code: 0x2A, hand: .right, finger: .rightPinky, row: 2, col: 12)

        // Row 3 TR-Q letters
        set("ö", "Ö", code: 0x2B, hand: .right, finger: .rightMiddle, row: 3, col: 8)
        set("ç", "Ç", code: 0x2F, hand: .right, finger: .rightRing, row: 3, col: 9)
        set(".", ":", code: 0x2C, hand: .right, finger: .rightPinky, row: 3, col: 10)

        // Option-layer symbols on macOS TR-Q
        func setOpt(_ ch: Character, code: CGKeyCode, hand: Hand, finger: Finger, row: Int, col: Int) {
            m[ch] = KeySpec(keyCode: code, needsShift: false, needsOption: true, hand: hand, finger: finger, row: row, col: col)
        }
        setOpt("@", code: 0x0C, hand: .left, finger: .leftPinky, row: 1, col: 1)
        setOpt("#", code: 0x14, hand: .left, finger: .leftMiddle, row: 0, col: 3)
        setOpt("$", code: 0x15, hand: .left, finger: .leftIndex, row: 0, col: 4)
        setOpt("{", code: 0x1A, hand: .right, finger: .rightIndex, row: 0, col: 7)
        setOpt("[", code: 0x1C, hand: .right, finger: .rightMiddle, row: 0, col: 8)
        setOpt("]", code: 0x19, hand: .right, finger: .rightRing, row: 0, col: 9)
        setOpt("}", code: 0x1D, hand: .right, finger: .rightPinky, row: 0, col: 10)
        setOpt("\\", code: 0x1B, hand: .right, finger: .rightPinky, row: 0, col: 11)
        setOpt("|", code: 0x18, hand: .right, finger: .rightPinky, row: 0, col: 12)
        setOpt("~", code: 0x1E, hand: .right, finger: .rightPinky, row: 1, col: 12)
        setOpt("`", code: 0x2A, hand: .right, finger: .rightPinky, row: 2, col: 12)

        return m
    }()

    /// macOS British (UK ISO) virtual keycode map.
    public static let ukKeyMap: [Character: KeySpec] = {
        var m = usKeyMap
        m["£"] = KeySpec(keyCode: 0x14, needsShift: true, hand: .left, finger: .leftMiddle, row: 0, col: 3)
        m["#"] = KeySpec(keyCode: 0x14, needsShift: false, needsOption: true, hand: .left, finger: .leftMiddle, row: 0, col: 3)
        m["§"] = KeySpec(keyCode: 0x0A, needsShift: false, hand: .left, finger: .leftPinky, row: 0, col: 0)
        m["±"] = KeySpec(keyCode: 0x0A, needsShift: true, hand: .left, finger: .leftPinky, row: 0, col: 0)
        m["`"] = KeySpec(keyCode: 0x32, needsShift: false, hand: .left, finger: .leftPinky, row: 3, col: 0)
        m["~"] = KeySpec(keyCode: 0x32, needsShift: true, hand: .left, finger: .leftPinky, row: 3, col: 0)
        return m
    }()

    /// macOS German QWERTZ (ISO) virtual keycode map.
    public static let deKeyMap: [Character: KeySpec] = {
        var m = usKeyMap

        func set(
            _ lower: Character,
            _ upper: Character?,
            code: CGKeyCode,
            hand: Hand,
            finger: Finger,
            row: Int,
            col: Int
        ) {
            m[lower] = KeySpec(keyCode: code, needsShift: false, hand: hand, finger: finger, row: row, col: col)
            if let upper = upper {
                m[upper] = KeySpec(keyCode: code, needsShift: true, hand: hand, finger: finger, row: row, col: col)
            }
        }

        // Swap Y and Z
        set("z", "Z", code: 0x10, hand: .right, finger: .rightIndex, row: 1, col: 6)
        set("y", "Y", code: 0x06, hand: .left, finger: .leftPinky, row: 3, col: 1)

        // Number row & punctuation overrides
        set("<", ">", code: 0x32, hand: .left, finger: .leftPinky, row: 3, col: 0)
        set("2", "\"", code: 0x13, hand: .left, finger: .leftRing, row: 0, col: 2)
        set("3", "§", code: 0x14, hand: .left, finger: .leftMiddle, row: 0, col: 3)
        set("6", "&", code: 0x16, hand: .right, finger: .rightIndex, row: 0, col: 6)
        set("7", "/", code: 0x1A, hand: .right, finger: .rightIndex, row: 0, col: 7)
        set("8", "(", code: 0x1C, hand: .right, finger: .rightMiddle, row: 0, col: 8)
        set("9", ")", code: 0x19, hand: .right, finger: .rightRing, row: 0, col: 9)
        set("0", "=", code: 0x1D, hand: .right, finger: .rightPinky, row: 0, col: 10)
        set("ß", "?", code: 0x1B, hand: .right, finger: .rightPinky, row: 0, col: 11)
        set("ü", "Ü", code: 0x21, hand: .right, finger: .rightPinky, row: 1, col: 11)
        set("+", "*", code: 0x1E, hand: .right, finger: .rightPinky, row: 1, col: 12)
        set("ö", "Ö", code: 0x29, hand: .right, finger: .rightPinky, row: 2, col: 10)
        set("ä", "Ä", code: 0x27, hand: .right, finger: .rightPinky, row: 2, col: 11)
        set("#", "'", code: 0x2A, hand: .right, finger: .rightPinky, row: 2, col: 12)
        set(",", ";", code: 0x2B, hand: .right, finger: .rightMiddle, row: 3, col: 8)
        set(".", ":", code: 0x2F, hand: .right, finger: .rightRing, row: 3, col: 9)
        set("-", "_", code: 0x2C, hand: .right, finger: .rightPinky, row: 3, col: 10)

        // German macOS Option-layer programming symbols
        m["["] = KeySpec(keyCode: 0x17, needsShift: false, needsOption: true, hand: .left, finger: .leftIndex, row: 0, col: 5)
        m["]"] = KeySpec(keyCode: 0x16, needsShift: false, needsOption: true, hand: .right, finger: .rightIndex, row: 0, col: 6)
        m["|"] = KeySpec(keyCode: 0x1A, needsShift: false, needsOption: true, hand: .right, finger: .rightIndex, row: 0, col: 7)
        m["{"] = KeySpec(keyCode: 0x1C, needsShift: false, needsOption: true, hand: .right, finger: .rightMiddle, row: 0, col: 8)
        m["}"] = KeySpec(keyCode: 0x19, needsShift: false, needsOption: true, hand: .right, finger: .rightRing, row: 0, col: 9)
        m["@"] = KeySpec(keyCode: 0x25, needsShift: false, needsOption: true, hand: .right, finger: .rightRing, row: 2, col: 9)
        m["~"] = KeySpec(keyCode: 0x2D, needsShift: false, needsOption: true, hand: .right, finger: .rightIndex, row: 3, col: 6)
        m["\\"] = KeySpec(keyCode: 0x1A, needsShift: true, needsOption: true, hand: .right, finger: .rightIndex, row: 0, col: 7)

        return m
    }()

    /// Geometrically adjacent lowercase letters for realistic neighbor-key typos.
    public static let lowercaseNeighborsUS: [Character: [Character]] = [
        "q": ["w", "a"],
        "w": ["q", "e", "s", "a"],
        "e": ["w", "r", "d", "s"],
        "r": ["e", "t", "f", "d"],
        "t": ["r", "y", "g", "f"],
        "y": ["t", "u", "h", "g"],
        "u": ["y", "i", "j", "h"],
        "i": ["u", "o", "k", "j"],
        "o": ["i", "p", "l", "k"],
        "p": ["o", "l"],
        "a": ["q", "w", "s", "z"],
        "s": ["a", "w", "e", "d", "x", "z"],
        "d": ["s", "e", "r", "f", "c", "x"],
        "f": ["d", "r", "t", "g", "v", "c"],
        "g": ["f", "t", "y", "h", "b", "v"],
        "h": ["g", "y", "u", "j", "n", "b"],
        "j": ["h", "u", "i", "k", "m", "n"],
        "k": ["j", "i", "o", "l", "m"],
        "l": ["k", "o", "p"],
        "z": ["a", "s", "x"],
        "x": ["z", "s", "d", "c"],
        "c": ["x", "d", "f", "v"],
        "v": ["c", "f", "g", "b"],
        "b": ["v", "g", "h", "n"],
        "n": ["b", "h", "j", "m"],
        "m": ["n", "j", "k"]
    ]

    public static let lowercaseNeighborsTRQ: [Character: [Character]] = {
        var n = lowercaseNeighborsUS
        n["u"] = ["y", "ı", "j", "h"]
        n["ı"] = ["u", "o", "k", "j"]
        n["o"] = ["ı", "p", "l", "k"]
        n["p"] = ["o", "ğ", "l", "ş"]
        n["ğ"] = ["p", "ü", "ş", "i"]
        n["ü"] = ["ğ", "i"]
        n["l"] = ["k", "o", "p", "ş", "ö"]
        n["ş"] = ["l", "p", "ğ", "i", "ç"]
        n["i"] = ["ş", "ğ", "ü"]
        n["m"] = ["n", "j", "k", "ö"]
        n["ö"] = ["m", "k", "l", "ç"]
        n["ç"] = ["ö", "l", "ş"]
        return n
    }()

    public static let lowercaseNeighborsDE: [Character: [Character]] = {
        var n = lowercaseNeighborsUS
        n["t"] = ["r", "z", "g", "f"]
        n["z"] = ["t", "u", "h", "g"]
        n["u"] = ["z", "i", "j", "h"]
        n["a"] = ["q", "w", "s", "y"]
        n["s"] = ["a", "w", "e", "d", "x", "y"]
        n["y"] = ["a", "s", "x"]
        n["x"] = ["y", "s", "d", "c"]
        n["p"] = ["o", "ü", "l", "ö"]
        n["ü"] = ["p", "ö", "ä"]
        n["l"] = ["k", "o", "p", "ö"]
        n["ö"] = ["l", "p", "ü", "ä"]
        n["ä"] = ["ö", "ü"]
        return n
    }()

    /// High-frequency English, code, Turkish, and German bigrams executed faster in bursts.
    public static let fastBigrams: Set<String> = [
        // English & programming
        "th", "he", "in", "er", "an", "re", "on", "at", "en", "nd",
        "ti", "es", "or", "te", "of", "ed", "is", "it", "al", "ar",
        "st", "to", "nt", "ng", "se", "ha", "as", "ou", "io", "le",
        "ve", "co", "me", "de", "hi", "ri", "ro", "ic", "ne", "ea",
        "ra", "ce", "li", "ch", "ll", "be", "ma", "si", "om", "ur",
        "pr", "tr", "un", "ex", "im", "fu", "et", "rn", "ns", "ct",
        // Turkish
        "la", "da", "bi", "ir", "ka", "ya", "ak", "el", "di", "il",
        "ek", "ol", "ta", "bu", "ba", "sa", "na", "ki", "ge", "ay",
        "lı", "ın", "ık", "şı", "ği",
        // German
        "ei", "ie", "ge", "sc", "un", "be", "zu", "au"
    ]

    public static func spec(for char: Character, layout: KeyboardLayoutKind = .us) -> KeySpec? {
        switch layout {
        case .us: return usKeyMap[char]
        case .trQ: return trQKeyMap[char]
        case .uk: return ukKeyMap[char]
        case .de: return deKeyMap[char]
        }
    }

    public static func neighbors(for char: Character, layout: KeyboardLayoutKind = .us) -> [Character]? {
        switch layout {
        case .us, .uk: return lowercaseNeighborsUS[char]
        case .trQ: return lowercaseNeighborsTRQ[char]
        case .de: return lowercaseNeighborsDE[char]
        }
    }
}
