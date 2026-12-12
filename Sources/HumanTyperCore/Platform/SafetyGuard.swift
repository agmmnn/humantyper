import AppKit
import CoreGraphics
import Foundation

/// Lightweight focus & Escape-key safety monitor that prevents accidental typing into the wrong app.
public final class SafetyGuard: @unchecked Sendable {
    public let stopOnEscape: Bool
    public let stopOnAppSwitch: Bool
    private var initialFrontmostPID: pid_t?

    public init(stopOnEscape: Bool = true, stopOnAppSwitch: Bool = true) {
        self.stopOnEscape = stopOnEscape
        self.stopOnAppSwitch = stopOnAppSwitch
    }

    /// Captures the frontmost application right before typing begins.
    public func arm() {
        if stopOnAppSwitch {
            initialFrontmostPID = NSWorkspace.shared.frontmostApplication?.processIdentifier
        }
    }

    /// Returns a human-readable halt reason if a safety condition tripped, else `nil`.
    public func checkViolation() -> String? {
        if stopOnEscape && CGEventSource.keyState(.hidSystemState, key: SpecialKey.escape) {
            return "Stopped by Escape key"
        }
        if stopOnAppSwitch, let expected = initialFrontmostPID {
            if let current = NSWorkspace.shared.frontmostApplication?.processIdentifier, current != expected {
                return "Stopped: active application changed"
            }
        }
        return nil
    }
}
