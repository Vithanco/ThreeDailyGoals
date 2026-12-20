//
//  PushNotification.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 06/02/2024.
//

import Foundation
@preconcurrency import UserNotifications
import tdgCoreMain

let id = "3dg.dailyCompssCheck"
let streakReminderId = "3dg.streakReminder"

@MainActor
public class PushNotificationDelegate: NSObject, @preconcurrency UNUserNotificationCenterDelegate {
    let compassCheckManager: CompassCheckManager

    init(compassCheckManager: CompassCheckManager) {
        self.compassCheckManager = compassCheckManager
    }

    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {

        // Determine the user action
        switch response.actionIdentifier {
        case UNNotificationDefaultActionIdentifier:
            Task {
                compassCheckManager.startCompassCheckNow()
            }
        default:
            break
        }

        completionHandler()
    }
}

@MainActor
public final class PushNotificationManager {
    // Use a computed accessor instead of a stored property
    private var center: UNUserNotificationCenter { UNUserNotificationCenter.current() }
    private var delegate: PushNotificationDelegate?

    // Injected dependencies
    private let preferences: CloudPreferences
    private let timeProvider: TimeProvider

    init(preferences: CloudPreferences, timeProvider: TimeProvider) {
        self.preferences = preferences
        self.timeProvider = timeProvider
    }

    func checkNotificationAuthorization() async -> Bool {
        let settings = await center.notificationSettings()
        return settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
    }

    func scheduleStreakReminderNotification() async {
        guard
            preferences.notificationsEnabled && preferences.daysOfCompassCheck >= 2 && !preferences.didCompassCheckToday
        else {
            center.removePendingNotificationRequests(withIdentifiers: [streakReminderId])
            return
        }

        center.removePendingNotificationRequests(withIdentifiers: [streakReminderId])

        // Schedule 1 hour before end of planning cycle (which is noon)
        let planningCycleEnd = timeProvider.getCompassCheckInterval().end
        let reminderTime = planningCycleEnd.addingTimeInterval(-Seconds.oneHour)

        // Don't schedule if reminder time has already passed
        guard reminderTime > timeProvider.now else { return }

        let components = timeProvider.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: reminderTime)

        let content = UNMutableNotificationContent()
        content.title = "Keep Your Streak Alive! 🔥"
        content.body =
            "You have a \(preferences.daysOfCompassCheck)-day streak - don't break it now! Time for your Compass Check."

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: streakReminderId, content: content, trigger: trigger)

        do {
            try await center.add(request)  // stays on MainActor, no extra Task, no captured stored property
        } catch {
            print("Not able to add streak reminder notification: \(error.localizedDescription)")
        }
    }

    func scheduleSystemPushNotification(model: CompassCheckManager) async {
        guard preferences.notificationsEnabled else {
            center.removePendingNotificationRequests(withIdentifiers: [id])
            return
        }

        if delegate == nil {
            delegate = PushNotificationDelegate(compassCheckManager: model)
            center.delegate = delegate
        }

        center.removePendingNotificationRequests(withIdentifiers: [id])

        do {
            let granted = try await center.requestAuthorization(options: [.alert, .badge])
            guard granted else { return }

            let content = UNMutableNotificationContent()
            content.title = "Time for the daily Compass Check!"
            content.body = "Click here for starting the Compass Check"

            let request = UNNotificationRequest(identifier: id, content: content, trigger: compassCheckTrigger)

            try await center.add(request)
        } catch {
            print("Authorization/scheduling failed: \(error.localizedDescription)")
        }
    }

    /// A repeating trigger can't skip today, so once today's check is done only the next reminder is scheduled.
    var compassCheckTrigger: UNCalendarNotificationTrigger {
        guard preferences.didCompassCheckToday else {
            return UNCalendarNotificationTrigger(
                dateMatching: preferences.compassCheckTimeComponents, repeats: true)
        }
        let components = timeProvider.calendar.dateComponents(
            [.year, .month, .day, .hour, .minute], from: preferences.firstCompassCheckTimeOfNextPeriod)
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    }

    /// Cancel all compass check related notifications
    func cancelCompassCheckNotifications() async {
        center.removePendingNotificationRequests(withIdentifiers: [id, streakReminderId])
    }
}
