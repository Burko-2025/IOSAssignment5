//
//  TimerManager.swift
//  IOSAssignment5 Watch App
//
//  Created by Kyle Burk on 2026-06-18.
//

import Foundation
import Combine
import UserNotifications
import WatchKit

// MARK: - Stopwatch Manager

/// Controls all stopwatch functionality for the watch app.
///
/// Responsibilities:
/// - Start, pause, and reset the stopwatch
/// - Track elapsed time
/// - Calculate progress for the circular UI indicator
/// - Play haptic feedback on start, stop, reset, and minute marks
/// - Handle notification permissions and local alerts
///
/// SwiftUI automatically updates the UI whenever a @Published value changes.
@MainActor
final class TimerManager: ObservableObject {

    // MARK: - Published Properties

    /// Total elapsed time in seconds since the stopwatch started.
    @Published private(set) var duration: TimeInterval

    /// Whether the stopwatch is currently running.
    @Published private(set) var isRunning: Bool = false

    /// Progress value between 0.0 and 1.0.
    ///
    /// This represents the current second within a 60-second cycle:
    /// - 0.0 = 0 seconds
    /// - 0.5 = 30 seconds
    /// - 1.0 = 60 seconds (resets visually)
    @Published private(set) var progress: Double = 0.0

    // MARK: - Private Properties

    /// Background task that drives the stopwatch updates.
    private var counterTask: Task<Void, Never>? = nil

    // MARK: - Initialization

    /// Creates a new stopwatch manager.
    ///
    /// Default state starts at 0 seconds elapsed.
    init(duration: TimeInterval = 0) {
        self.duration = duration
        updateProgress()
    }

    // MARK: - Public Controls

    /// Starts the stopwatch.
    func start() {

        guard !isRunning else { return }

        isRunning = true

        counterTask = Task { [weak self] in
            await self?.runTimerLoop()
        }

        playStartStopHaptic()
    }

    /// Pauses the stopwatch.
    func pause() {

        guard isRunning else { return }

        isRunning = false

        counterTask?.cancel()
        counterTask = nil

        playStartStopHaptic()
    }

    /// Resets stopwatch back to 0.
    func reset() {

        isRunning = false

        counterTask?.cancel()
        counterTask = nil

        duration = 0
        updateProgress()

        removePendingCompletionNotification()

        playStartStopHaptic()
    }

    /// Toggles between start and pause states.
    func toggle() {
        isRunning ? pause() : start()
    }

    // MARK: - Haptics

    /// Plays a short haptic feedback for user interaction.
    private func playStartStopHaptic() {
        WKInterfaceDevice.current().play(.notification)
    }

    // MARK: - Stopwatch Loop

    /// Main stopwatch update loop.
    ///
    /// Runs while stopwatch is active and updates elapsed time once per second.
    private func runTimerLoop() async {

        let startDate = Date()
        var nextTick = startDate

        while isRunning {

            do {
                try await Task.sleep(nanoseconds: 250_000_000)
            } catch {
                break
            }

            let now = Date()

            let elapsedTime = now.timeIntervalSince(nextTick)

            if elapsedTime >= 1.0 {

                let wholeSeconds = floor(elapsedTime)

                // Increase elapsed time (stopwatch behavior)
                duration += wholeSeconds

                nextTick = now

                updateProgress()

                // 🔔 Haptic every full minute (1:00, 2:00, etc.)
                if Int(duration) % 60 == 0 && duration > 0 {
                    playStartStopHaptic()
                }
            }

            if Task.isCancelled {
                break
            }
        }

        isRunning = false
        counterTask = nil
    }

    // MARK: - Progress

    /// Updates circular progress indicator.
    ///
    /// Shows progress within the current minute cycle.
    private func updateProgress() {
        progress = Double(Int(duration) % 60) / 60.0
    }

    // MARK: - Notifications

    /// Removes any pending stopwatch notifications.
    private func removePendingCompletionNotification() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(
                withIdentifiers: [
                    "StopwatchTimerCompletion"
                ]
            )
    }

    /// Sends a local notification immediately.
    private func sendImmediateNotification() async {

        let center = UNUserNotificationCenter.current()

        let content = UNMutableNotificationContent()
        content.title = "Stopwatch"
        content.body = "Timer has completed"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "StopwatchTimerImmediate-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )

        try? await center.add(request)
    }

    // MARK: - Permissions

    /// Requests notification permission if not already granted.
    func requestNotificationPermissionIfNeeded() {

        let center = UNUserNotificationCenter.current()

        center.getNotificationSettings { settings in
            guard settings.authorizationStatus != .authorized else { return }

            center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
        }
    }

    // MARK: - Formatting

    /// Formats elapsed time into MM:SS display.
    func formattedCount() -> String {

        let sec = Int(max(0, round(duration)))

        let minutes = sec / 60
        let seconds = sec % 60

        return String(format: "%02d:%02d", minutes, seconds)
    }
}
