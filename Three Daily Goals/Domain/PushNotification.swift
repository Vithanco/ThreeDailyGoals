//
//  PushNotification.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 06/02/2024.
//

import Foundation
import Observation
@preconcurrency import UserNotifications
import os
import tdgCoreMain

private let logger = Logger(
    subsystem: Bundle.safeSubsystem,
    category: String(describing: PushNotificationManager.self)
)

@MainActor
protocol ReminderCenter: AnyObject {
    var delegate: (any UNUserNotificationCenterDelegate)? { get set }
    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool
    func add(_ request: UNNotificationRequest) async throws
    func removeAllPendingNotificationRequests()
}

extension UNUserNotificationCenter: ReminderCenter {}

@MainActor
public class PushNotificationDelegate: NSObject, @preconcurrency UNUserNotificationCenterDelegate {
    private weak var compassCheckManager: CompassCheckManager?

    init(compassCheckManager: CompassCheckManager) {
        self.compassCheckManager = compassCheckManager
    }

    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        handleTap(actionIdentifier: response.actionIdentifier)
        completionHandler()
    }

    func handleTap(actionIdentifier: String) {
        guard actionIdentifier == UNNotificationDefaultActionIdentifier else { return }
        compassCheckManager?.startCompassCheckNow()
    }

    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler(presentationOptions)
    }

    var presentationOptions: UNNotificationPresentationOptions {
        compassCheckManager?.isCheckOnScreen == true ? [] : [.banner, .list, .sound]
    }
}

@MainActor
@Observable
public final class PushNotificationManager {
    /// Planned one by one, because a repeating reminder can't leave out a period that is already done
    private static let daysAhead = 14

    private let center: (any ReminderCenter)?
    private var delegate: PushNotificationDelegate?
    @ObservationIgnored private(set) var scheduling: Task<Void, Never>? {
        willSet { scheduling?.cancel() }
    }

    private var isAllowed: Bool?

    var areRemindersBlocked: Bool { isAllowed == false }

    var nextReminder: Date? {
        guard isAllowed == true else { return nil }
        return [preferences.nextOpenCheckTime, streakReminderTime].compactMap(\.self).min()
    }

    var isTodaysReminderSkipped: Bool {
        guard preferences.didCompassCheckToday, let nextReminder else { return false }
        return !timeProvider.isToday(nextReminder)
    }

    private let preferences: CloudPreferences
    private let timeProvider: TimeProvider

    init(preferences: CloudPreferences, timeProvider: TimeProvider, center: (any ReminderCenter)?) {
        self.preferences = preferences
        self.timeProvider = timeProvider
        self.center = center
    }

    /// Has to happen while the app launches, or a tap that launched it gets lost.
    func handleReminders(with compassCheckManager: CompassCheckManager) {
        delegate = PushNotificationDelegate(compassCheckManager: compassCheckManager)
        center?.delegate = delegate
    }

    func rescheduleReminders() {
        guard let center else { return }
        scheduling = Task {
            guard !Task.isCancelled else { return }
            center.removeAllPendingNotificationRequests()
            guard preferences.notificationsEnabled else {
                isAllowed = nil
                return
            }
            // The Mac reports a denial as an error
            let isGranted = (try? await center.requestAuthorization(options: [.alert, .badge, .sound])) ?? false
            guard !Task.isCancelled else { return }
            isAllowed = isGranted
            guard isGranted else { return }
            do {
                for request in plannedReminders {
                    guard !Task.isCancelled else { return }
                    try await center.add(request)
                }
            } catch {
                logger.error("Could not schedule the reminders: \(error)")
            }
        }
    }

    private var plannedReminders: [UNNotificationRequest] {
        dailyReminders + [streakReminder].compactMap(\.self)
    }

    private var dailyReminders: [UNNotificationRequest] {
        let first = preferences.nextOpenCheckTime
        return (0..<Self.daysAhead).compactMap { day in
            timeProvider.date(byAdding: .day, value: day, to: first).map { date in
                reminder(
                    id: "3dg.dailyCompassCheck.\(day)", title: "Time for the daily Compass Check!",
                    body: "Click here for starting the Compass Check", at: date)
            }
        }
    }

    private var streakReminderTime: Date? {
        guard preferences.daysOfCompassCheck >= 2 else { return nil }

        let periodEnd = timeProvider.getCompassCheckInterval().end
        let openPeriodEnd = preferences.didCompassCheckToday ? timeProvider.addADay(periodEnd) : periodEnd
        let date = openPeriodEnd.addingTimeInterval(-Seconds.oneHour)
        return date > timeProvider.now ? date : nil
    }

    private var streakReminder: UNNotificationRequest? {
        streakReminderTime.map { date in
            reminder(
                id: "3dg.streakReminder", title: "Keep Your Streak Alive! 🔥",
                body:
                    "You have a \(preferences.daysOfCompassCheck)-day streak - don't break it now! Time for your Compass Check.",
                at: date)
        }
    }

    private func reminder(id: String, title: String, body: String, at date: Date) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let components = timeProvider.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        return UNNotificationRequest(
            identifier: id, content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false))
    }
}
