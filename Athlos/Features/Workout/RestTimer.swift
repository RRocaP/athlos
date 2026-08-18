//  RestTimer.swift — Chassis · Features/Workout
//
//  Deadline-based, never a decrementing counter. State is an `endDate` plus a 0.25 s repaint,
//  so a locked screen, a phone call or a dropped frame cannot make it drift. When the app
//  leaves the foreground a single local notification takes over; returning cancels it and
//  fires the completion if it elapsed while away.
//
//  Owned by the loop, not by `AppStore`: the timer is ephemeral, never persisted, and dies
//  with the screen. Nothing in the log depends on it.

import Foundation
import Observation
import UserNotifications

@MainActor
@Observable
final class RestTimer {

    private(set) var endDate: Date?
    private(set) var totalSeconds: Int = 0
    private(set) var label: String = ""
    private(set) var now: Date = .now

    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private let centre = UNUserNotificationCenter.current()
    @ObservationIgnored private static let noteID = "chassis.rest"
    /// One prompt per run, whichever timer instance gets there first.
    @ObservationIgnored private static var hasAsked = false

    var isRunning: Bool { endDate != nil }

    var remaining: Int {
        guard let end = endDate else { return 0 }
        return max(0, Int(end.timeIntervalSince(now).rounded(.up)))
    }

    /// 0 → 1 as the rest elapses. Drives the ring, never the number.
    var fraction: Double {
        guard totalSeconds > 0 else { return 0 }
        return min(1, max(0, 1 - Double(remaining) / Double(totalSeconds)))
    }

    var clock: String {
        let r = remaining
        return String(format: "%d:%02d", r / 60, r % 60)
    }

    // MARK: Lifecycle

    /// Starting a new set restarts the rest rather than queuing a second one.
    func start(seconds: Int, label: String) {
        guard seconds > 0 else { return }
        totalSeconds = seconds
        self.label = label
        endDate = Date().addingTimeInterval(TimeInterval(seconds))
        now = .now
        startTicking()
        // The permission prompt belongs here, behind a real rest timer, not on the workout
        // screen's onAppear — a system alert over an empty session interrupts the loop
        // before a single set has been logged, and asks for something not yet needed.
        requestNotificationPermissionOnce()
    }

    func extend(by seconds: Int) {
        guard let end = endDate else { return }
        totalSeconds += seconds
        endDate = end.addingTimeInterval(TimeInterval(seconds))
        scheduleNotificationIfNeeded()
    }

    func skip() { stop() }

    func stop() {
        ticker?.invalidate()
        ticker = nil
        endDate = nil
        totalSeconds = 0
        label = ""
        centre.removePendingNotificationRequests(withIdentifiers: [Self.noteID])
    }

    private func startTicking() {
        ticker?.invalidate()
        let t = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        ticker = t
    }

    private func tick() {
        now = .now
        if let end = endDate, now >= end { complete() }
    }

    private func complete() {
        Feedback.restDone()
        stop()
    }

    // MARK: Background

    /// Asked once per run, the first time a rest actually starts. A refusal costs the
    /// notification and nothing else — the timer keeps perfect time either way, because it
    /// reads the wall clock rather than counting ticks.
    private func requestNotificationPermissionOnce() {
        guard !Self.hasAsked else { return }
        Self.hasAsked = true
        centre.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func scenePhaseChanged(active: Bool) {
        if active {
            centre.removePendingNotificationRequests(withIdentifiers: [Self.noteID])
            now = .now
            if let end = endDate, now >= end { complete() }
        } else {
            scheduleNotificationIfNeeded()
        }
    }

    private func scheduleNotificationIfNeeded() {
        guard let end = endDate else { return }
        let seconds = end.timeIntervalSinceNow
        guard seconds > 0.5 else { return }
        centre.removePendingNotificationRequests(withIdentifiers: [Self.noteID])
        let content = UNMutableNotificationContent()
        content.title = "Rest is over"
        content.body = label.isEmpty ? "Next set." : "\(label) — next set."
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        centre.add(UNNotificationRequest(identifier: Self.noteID, content: content, trigger: trigger))
    }
}
