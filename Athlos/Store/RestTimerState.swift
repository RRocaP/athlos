//  RestTimerState.swift — Chassis
//  Ephemeral rest-clock state. Never written to the log file: a rest timer that survived a
//  relaunch would be a lie about how long the athlete actually rested.
//
//  Deadline-based, not a decrementing counter. The only stored quantity is `endDate`, so a
//  backgrounded app, a locked screen or a dropped frame cannot make the clock drift. The view
//  supplies `now` (a TimelineView schedule); this type never owns a Timer.

import Foundation

public struct RestTimerState: Hashable, Sendable {

    /// When the rest is up. nil means no rest is running.
    public private(set) var endDate: Date?
    /// The full prescribed rest, in seconds, including any extension.
    public private(set) var totalSeconds: Int = 0
    /// What the athlete is resting from — "Back squat · set 3".
    public private(set) var label: String = ""

    public init() {}

    public var isRunning: Bool { endDate != nil }

    /// Seconds left at `now`, floored at zero.
    public func remaining(at now: Date) -> Int {
        guard let endDate else { return 0 }
        return max(0, Int(endDate.timeIntervalSince(now).rounded(.up)))
    }

    /// 0 at the start of the rest, 1 when it is up.
    public func fraction(at now: Date) -> Double {
        guard totalSeconds > 0 else { return 0 }
        return min(1, max(0, 1 - Double(remaining(at: now)) / Double(totalSeconds)))
    }

    /// "2:30". Monospaced digits are the caller's job.
    public func clock(at now: Date) -> String {
        let r = remaining(at: now)
        return String(format: "%d:%02d", r / 60, r % 60)
    }

    public func isDone(at now: Date) -> Bool { isRunning && remaining(at: now) == 0 }

    public mutating func start(seconds: Int, label: String, from now: Date = Date()) {
        guard seconds > 0 else { stop(); return }
        totalSeconds = seconds
        self.label = label
        endDate = now.addingTimeInterval(TimeInterval(seconds))
    }

    /// Add time to a running rest. No-op when nothing is running.
    public mutating func extend(_ seconds: Int) {
        guard let endDate, seconds > 0 else { return }
        totalSeconds += seconds
        self.endDate = endDate.addingTimeInterval(TimeInterval(seconds))
    }

    public mutating func stop() {
        endDate = nil
        totalSeconds = 0
        label = ""
    }
}
