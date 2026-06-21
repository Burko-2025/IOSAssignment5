//
//  ContentView.swift
//  IOSAssignment5 Watch App
//
//  Created by Kyle Burk on 2026-06-18.
//

import SwiftUI
import UserNotifications

struct ContentView: View {

    // MARK: - Timer Manager

    // Creates and owns the stopwatch manager.
    // @StateObject ensures the object stays alive even when
    // SwiftUI redraws the view.
    @StateObject private var timerManager = TimerManager()

    // MARK: - Navigation

    // Controls which screen is currently visible.
    // 0 = Stopwatch screen
    // 1 = Saved Times screen
    @State private var selectedTab = 0

    // UserDefaults key used to store saved times.
    private let savedTimesKey = "savedTimesKey"

    // MARK: - Saved Times

    // Stores all stopwatch times saved by the user.
    @State private var savedTimes: [String] = []

    var body: some View {

        VStack(spacing: 0) {

            // MARK: - Top Navigation Buttons

            // Simple tab navigation between
            // Stopwatch and Saved Times screens.
            HStack {

                Button("Stopwatch") {
                    selectedTab = 0
                }

                Button("Saved Times") {
                    selectedTab = 1
                }
            }

            // Display the appropriate screen
            // depending on which tab is selected.
            if selectedTab == 0 {

                stopwatchView

            } else {

                completedView
                    .frame(maxHeight: .infinity)
            }
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )

        // Runs when the view first appears.
        .onAppear {

            // Request notification permission.
            timerManager.requestNotificationPermissionIfNeeded()

            // Load previously saved times from UserDefaults.
            savedTimes = UserDefaults.standard.stringArray(
                forKey: savedTimesKey
            ) ?? []
        }
    }

    // MARK: - Stopwatch Screen

    /// Main stopwatch interface.
    ///
    /// Contains:
    /// - Stopwatch time display
    /// - Progress ring
    /// - Start / Stop button
    /// - Reset button
    /// - Save button
    private var stopwatchView: some View {

        VStack(spacing: 12) {

            // Displays the current stopwatch time
            // in MM:SS format.
            Text(timerManager.formattedCount())
                .font(
                    .system(
                        size: 28,
                        weight: .semibold,
                        design: .rounded
                    )
                )

            // Circular progress indicator.
            // Currently fills once every minute.
            ProgressView(
                value: timerManager.progress
            )
            .progressViewStyle(
                CircularProgressViewStyle()
            )
            .scaleEffect(1.8)
            .frame(width: 35, height: 35)

            // MARK: - Stopwatch Controls

            HStack(spacing: 10) {

                // Start / Stop button.
                Button(action: {

                    // Toggles between running
                    // and paused states.
                    timerManager.toggle()

                }) {

                    Label(
                        timerManager.isRunning
                            ? "Stop"
                            : "Start",

                        systemImage:
                            timerManager.isRunning
                            ? "pause.fill"
                            : "play.fill"
                    )
                    .font(
                        .system(
                            size: 16,
                            weight: .semibold
                        )
                    )
                }
                .frame(width: 90)
                .padding(.vertical, -4)
                .controlSize(.mini)
                .labelStyle(.titleAndIcon)

                // Reset button.
                Button(action: {

                    // Returns stopwatch to 00:00.
                    timerManager.reset()

                }) {

                    Label(
                        "Reset",
                        systemImage:
                            "arrow.counterclockwise"
                    )
                    .font(
                        .system(
                            size: 16,
                            weight: .semibold
                        )
                    )
                }
                .frame(width: 90)
                .padding(.vertical, 2)
                .controlSize(.mini)
                .labelStyle(.titleAndIcon)
            }

            // MARK: - Save Current Time

            Button(action: {

                // Get current stopwatch time.
                let currentTime =
                    timerManager.formattedCount()

                // Add it to the saved times array.
                savedTimes.append(currentTime)

                // Persist the updated array so it
                // remains after the app closes.
                UserDefaults.standard.set(
                    savedTimes,
                    forKey: savedTimesKey
                )

                // Debug output in Xcode console.
                print(savedTimes)

            }) {

                Label(
                    "Save",
                    systemImage:
                        "square.and.arrow.down"
                )
            }
            .controlSize(.mini)
            .labelStyle(.titleAndIcon)
        }
    }

    // MARK: - Saved Times Screen

    /// Displays all stopwatch times
    /// previously saved by the user.
    private var completedView: some View {

        VStack(spacing: 0) {

            // Pushes content toward the center.
            Spacer(minLength: 0)

            // Show placeholder text if there
            // are no saved times.
            if savedTimes.isEmpty {

                Text("No Saved Times")
                    .font(.caption)

            } else {

                // Scrollable list of saved times.
                ScrollView {

                    VStack(
                        alignment: .leading,
                        spacing: 6
                    ) {

                        // Display every saved time.
                        ForEach(
                            savedTimes.indices,
                            id: \.self
                        ) { index in

                            Text(savedTimes[index])
                                .font(.caption2)
                        }
                    }

                    // Align text to left edge.
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                }

                // Gives the list a fixed height
                // so the layout remains consistent.
                .frame(height: 120)
            }

            // Pushes reset button toward bottom.
            Spacer(minLength: 0)

            // MARK: - Clear Saved Times

            Button(role: .destructive) {

                // Remove all saved times.
                savedTimes.removeAll()

                // Save empty array to UserDefaults.
                UserDefaults.standard.set(
                    savedTimes,
                    forKey: savedTimesKey
                )

            } label: {

                Text("Reset Saved Times")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }

        // Allows this screen to use
        // all available watch screen space.
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
    }
}

#Preview {
    ContentView()
}

