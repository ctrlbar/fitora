import Combine
import SwiftUI
import UIKit
import UserNotifications

/// Schedules the "rest is over" notification for when the app is in the background.
/// A protocol so tests can check scheduling without the system notification center.
nonisolated protocol RestNotificationScheduling {
    func scheduleRestEnd(in seconds: TimeInterval)
    func cancelRestEnd()
}

/// The real scheduler, backed by `UNUserNotificationCenter`.
nonisolated struct RestNotificationScheduler: RestNotificationScheduling {
    private static let identifier = "restTimer"

    func scheduleRestEnd(in seconds: TimeInterval) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.identifier])
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = "Rest Timer Complete"
            content.body = "Your rest period is over. Ready for the next set!"
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(seconds, 1), repeats: false)
            UNUserNotificationCenter.current()
                .add(UNNotificationRequest(identifier: Self.identifier, content: content, trigger: trigger))
        }
    }

    func cancelRestEnd() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.identifier])
    }
}

/// The rest timer between sets.
///
/// It stores *when the rest ends*, not a countdown that is decremented every
/// second. The old timer subtracted 1 per tick, so it fell behind whenever ticks
/// were delayed (scrolling pauses default-mode timers), ignored +/-5 s while
/// running (the end time and notification stayed put), and after finishing
/// restarted from 0 (issue H6). Here, `remaining` is always `endDate - now`.
///
/// It is its own `ObservableObject` so its once-a-second updates only redraw the
/// views that show it, instead of every view observing the app's main model.
@MainActor
final class RestTimer: ObservableObject {

    /// The chosen rest length, used by the next `start()`.
    @Published private(set) var duration: TimeInterval = 60
    /// When the current rest ends; nil when not running.
    @Published private(set) var endDate: Date?
    /// Seconds left: counts down while running, otherwise the chosen length.
    @Published private(set) var remaining: TimeInterval = 60
    @Published var showCompletionBanner = false

    var isRunning: Bool { endDate != nil }

    /// Called when a rest finishes (in addition to the banner and haptic).
    var onComplete: (() -> Void)?

    static let minimumSeconds: TimeInterval = 5
    static let defaultSeconds: TimeInterval = 60

    private let notifications: RestNotificationScheduling
    private let now: () -> Date
    private let usesSystemTimer: Bool
    private var ticker: Timer?

    init(notifications: RestNotificationScheduling = RestNotificationScheduler(),
         now: @escaping () -> Date = Date.init,
         usesSystemTimer: Bool = true) {
        self.notifications = notifications
        self.now = now
        self.usesSystemTimer = usesSystemTimer
    }

    func start() {
        let end = now().addingTimeInterval(duration)
        endDate = end
        remaining = duration
        notifications.scheduleRestEnd(in: duration)
        startTicking()
    }

    func stop() {
        endDate = nil
        remaining = duration
        notifications.cancelRestEnd()
        stopTicking()
    }

    /// Picks a preset length. If running, restarts with it.
    func setDuration(_ seconds: TimeInterval) {
        duration = max(Self.minimumSeconds, seconds)
        if isRunning { start() } else { remaining = duration }
    }

    /// +5 / -5 s: moves the end time while running, otherwise changes the length.
    func adjust(by delta: TimeInterval) {
        if let end = endDate {
            let newRemaining = max(Self.minimumSeconds, end.timeIntervalSince(now()) + delta)
            endDate = now().addingTimeInterval(newRemaining)
            remaining = newRemaining
            notifications.scheduleRestEnd(in: newRemaining)
        } else {
            duration = max(Self.minimumSeconds, duration + delta)
            remaining = duration
        }
    }

    func reset() {
        stop()
        duration = Self.defaultSeconds
        remaining = duration
    }

    /// Recomputes `remaining` from the clock and completes the rest if it's over.
    /// Called by the internal timer, and when the app returns to the foreground.
    func tick() {
        guard let end = endDate else { return }
        let left = end.timeIntervalSince(now())
        if left <= 0 {
            complete()
        } else {
            remaining = left
        }
    }

    private func complete() {
        endDate = nil
        remaining = duration
        stopTicking()
        notifications.cancelRestEnd()
        onComplete?()
        guard usesSystemTimer else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation { showCompletionBanner = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            withAnimation { self?.showCompletionBanner = false }
        }
    }

    private func startTicking() {
        guard usesSystemTimer, ticker == nil else { return }
        // Added in .common mode so it keeps firing while the user scrolls.
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    private func stopTicking() {
        ticker?.invalidate()
        ticker = nil
    }
}

/// Formats seconds as mm:ss.
enum TimeFormat {
    /// For countdowns: rounds up, so 59.4 s left shows 01:00 and 0.4 s shows 00:01.
    static func countdown(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}
