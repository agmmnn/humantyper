import AppKit
import ApplicationServices
import CoreGraphics
import Foundation

public enum DispatchError: Error, CustomStringConvertible {
    case accessibilityPermissionDenied
    case eventSourceCreationFailed
    case cancelled(reason: String)

    public var description: String {
        switch self {
        case .accessibilityPermissionDenied:
            return """
            macOS Accessibility permission is required to post keyboard events.
            Grant access in: System Settings → Privacy & Security → Accessibility (or Device Control and Data Access).
            Tip: Run `humantyper --open-settings` to open the settings pane directly.
            """
        case .eventSourceCreationFailed:
            return "Failed to create CGEventSource."
        case .cancelled(let reason):
            return reason
        }
    }
}

/// Thread-safe control handle supporting Cancel, Pause, and Resume for active typing jobs.
public final class DispatchControl: @unchecked Sendable {
    private let lock = NSLock()
    private var _isCancelled = false
    private var _isPaused = false
    private var _cancelReason = "Stopped by user"

    public init() {}

    public var isCancelled: Bool {
        lock.lock()
        defer { lock.unlock() }
        return _isCancelled
    }

    public var isPaused: Bool {
        lock.lock()
        defer { lock.unlock() }
        return _isPaused
    }

    public var cancelReason: String {
        lock.lock()
        defer { lock.unlock() }
        return _cancelReason
    }

    public func cancel(reason: String = "Stopped by user") {
        lock.lock()
        _isCancelled = true
        _isPaused = false
        _cancelReason = reason
        lock.unlock()
    }

    public func pause() {
        lock.lock()
        if !_isCancelled { _isPaused = true }
        lock.unlock()
    }

    public func resume() {
        lock.lock()
        _isPaused = false
        lock.unlock()
    }
}

public final class EventDispatcher {
    public init() {}

    public static func checkAccessibilityPermission(prompt: Bool = false) -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: prompt] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    public static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    public func dispatch(
        _ schedule: TypingSchedule,
        control: DispatchControl? = nil,
        safetyGuard: SafetyGuard? = nil,
        onProgress: ((Int, Int) -> Void)? = nil
    ) throws {
        guard Self.checkAccessibilityPermission(prompt: true) else {
            throw DispatchError.accessibilityPermissionDenied
        }
        guard let source = CGEventSource(stateID: .hidSystemState) else {
            throw DispatchError.eventSourceCreationFailed
        }

        safetyGuard?.arm()

        var startNs = DispatchTime.now().uptimeNanoseconds
        let total = schedule.events.count
        var activeFlags: CGEventFlags = []
        var lastShiftCode: CGKeyCode = SpecialKey.leftShift
        var lastOptionCode: CGKeyCode = SpecialKey.rightOption

        for (index, event) in schedule.events.enumerated() {
            // Loop handles pause/resume cleanly at any point before firing `event`
            while true {
                if control?.isPaused == true {
                    if !activeFlags.isEmpty {
                        releaseModifiersIfHeld(activeFlags: activeFlags, shiftCode: lastShiftCode, optionCode: lastOptionCode, source: source)
                    }
                    let pauseStart = DispatchTime.now().uptimeNanoseconds
                    while control?.isPaused == true {
                        if control?.isCancelled == true {
                            throw DispatchError.cancelled(reason: control?.cancelReason ?? "Stopped")
                        }
                        usleep(20_000)
                    }
                    let pausedDuration = DispatchTime.now().uptimeNanoseconds &- pauseStart
                    startNs &+= pausedDuration
                    safetyGuard?.arm()
                    continue
                }

                let targetNs = startNs &+ UInt64(max(event.timestampMs, 0.0) * 1_000_000.0)
                if let stopReason = waitUntil(uptimeNanoseconds: targetNs, control: control, safetyGuard: safetyGuard) {
                    releaseModifiersIfHeld(activeFlags: activeFlags, shiftCode: lastShiftCode, optionCode: lastOptionCode, source: source)
                    throw DispatchError.cancelled(reason: stopReason)
                }

                if control?.isPaused == true {
                    continue
                }
                break
            }

            if event.kind == .flagsChanged {
                activeFlags = event.flags
                if event.keyCode == SpecialKey.leftShift || event.keyCode == SpecialKey.rightShift {
                    lastShiftCode = event.keyCode
                } else if event.keyCode == SpecialKey.leftOption || event.keyCode == SpecialKey.rightOption {
                    lastOptionCode = event.keyCode
                }
            }

            post(event, source: source)
            onProgress?(index + 1, total)
        }
    }

    /// Returns a stop reason string if cancelled or safety-tripped, else `nil`.
    private func waitUntil(
        uptimeNanoseconds targetNs: UInt64,
        control: DispatchControl?,
        safetyGuard: SafetyGuard?
    ) -> String? {
        while true {
            if control?.isCancelled == true {
                return control?.cancelReason ?? "Stopped by user"
            }
            if control?.isPaused == true {
                return nil
            }
            if let violation = safetyGuard?.checkViolation() {
                control?.cancel(reason: violation)
                return violation
            }
            let now = DispatchTime.now().uptimeNanoseconds
            if now >= targetNs {
                return nil
            }
            let remainingNs = targetNs - now
            if remainingNs > 20_000_000 {
                usleep(15_000)
            } else if remainingNs > 2_000_000 {
                let sleepUs = UInt32((remainingNs - 1_000_000) / 1_000)
                usleep(sleepUs)
            } else if remainingNs > 200_000 {
                usleep(100)
            } else {
                sched_yield()
            }
        }
    }

    private func releaseModifiersIfHeld(
        activeFlags: CGEventFlags,
        shiftCode: CGKeyCode,
        optionCode: CGKeyCode,
        source: CGEventSource
    ) {
        if activeFlags.contains(.maskShift),
           let cgEvent = CGEvent(keyboardEventSource: source, virtualKey: shiftCode, keyDown: false) {
            cgEvent.type = .flagsChanged
            cgEvent.flags = []
            cgEvent.post(tap: .cghidEventTap)
        }
        if activeFlags.contains(.maskAlternate),
           let cgEvent = CGEvent(keyboardEventSource: source, virtualKey: optionCode, keyDown: false) {
            cgEvent.type = .flagsChanged
            cgEvent.flags = []
            cgEvent.post(tap: .cghidEventTap)
        }
    }

    private func post(_ scheduled: ScheduledKeyEvent, source: CGEventSource) {
        switch scheduled.kind {
        case .flagsChanged:
            let isDown = scheduled.flags.contains(.maskShift) || scheduled.flags.contains(.maskAlternate)
            guard let cgEvent = CGEvent(
                keyboardEventSource: source,
                virtualKey: scheduled.keyCode,
                keyDown: isDown
            ) else { return }
            cgEvent.type = .flagsChanged
            cgEvent.flags = scheduled.flags
            cgEvent.post(tap: .cghidEventTap)

        case .keyDown, .keyUp:
            let isDown = (scheduled.kind == .keyDown)
            guard let cgEvent = CGEvent(
                keyboardEventSource: source,
                virtualKey: scheduled.keyCode,
                keyDown: isDown
            ) else { return }
            cgEvent.flags = scheduled.flags

            if let uStr = scheduled.unicodeString {
                var utf16 = Array(uStr.utf16)
                cgEvent.keyboardSetUnicodeString(stringLength: utf16.count, unicodeString: &utf16)
            }

            cgEvent.post(tap: .cghidEventTap)
        }
    }
}
