import Carbon
import Foundation

/// Detects the active macOS keyboard input source and maps it to a `KeyboardLayoutKind`.
public enum InputSourceDetector {
    public static func currentInputSourceID() -> String? {
        let fetch: () -> String? = {
            guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(),
                  let rawPtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else {
                return nil
            }
            return Unmanaged<CFString>.fromOpaque(rawPtr).takeUnretainedValue() as String
        }

        if Thread.isMainThread {
            return fetch()
        }
        return DispatchQueue.main.sync(execute: fetch)
    }

    public static func detectLayout(fallback: KeyboardLayoutKind = .us) -> KeyboardLayoutKind {
        guard let sourceID = currentInputSourceID()?.lowercased() else {
            return fallback
        }
        return mapInputSourceID(sourceID, fallback: fallback)
    }

    public static func mapInputSourceID(_ sourceID: String, fallback: KeyboardLayoutKind = .us) -> KeyboardLayoutKind {
        let lower = sourceID.lowercased()
        if lower.contains("turkish") && !lower.contains("turkish-f") && !lower.contains("turkishf") {
            return .trQ
        }
        if lower.contains("british") || lower.contains(".uk") {
            return .uk
        }
        if lower.contains("german") || lower.contains("austrian") {
            return .de
        }
        if lower.contains("us") || lower.contains("abc") {
            return .us
        }
        return fallback
    }
}
