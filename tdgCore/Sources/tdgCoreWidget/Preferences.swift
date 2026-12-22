//  Preferences.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 28/01/2024.
//

import CloudKit
import Foundation
import SwiftUI
import os

private let logger = Logger(
    subsystem: Bundle.safeSubsystem,
    category: String(describing: CloudPreferences.self)
)

/// Dates sync between devices with different locales, so they are stored as ISO 8601.
enum CloudDate {
    static func string(from date: Date) -> String {
        date.formatted(.iso8601)
    }

    static func date(from string: String) -> Date? {
        if let date = try? Date(string, strategy: .iso8601) {
            return date
        }
        return legacyFormatters.lazy.compactMap { $0.date(from: string) }.first
    }

    /// Older app versions stored dates as localised text in the writing device's locale.
    private static let legacyFormatters: [DateFormatter] =
        ([Locale.current] + ["en_US", "en_GB", "de_DE"].map(Locale.init(identifier:))).map { locale in
            let formatter = DateFormatter()
            formatter.locale = locale
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            return formatter
        }
}

public struct StorageKeys: Sendable {
    public let id: String

    private init(_ id: String) {
        self.id = id
    }

    public static let daysOfCompassCheck = StorageKeys("daysOfCompassCheck")
    public static let longestStreak = StorageKeys("longestStreak")
    public static let currentCompassCheckIntervalStart = StorageKeys("currentCompassCheckIntervalStart")
    public static let currentCompassCheckIntervalEnd = StorageKeys("currentCompassCheckIntervalEnd")
    public static let accentColorString = StorageKeys("accentColorString")
    public static let expiryAfter = StorageKeys("expiryAfter")
    public static let lastCompassCheckString = StorageKeys("lastCompassCheckString")

    public static let compassCheckTimeHour = StorageKeys("compassCheckTimeHour")
    public static let compassCheckTimeMinute = StorageKeys("compassCheckTimeMinute")
    public static let currentCompassCheckStepId = StorageKeys("currentCompassCheckStepId")
    public static let currentCompassCheckPeriodStart = StorageKeys("currentCompassCheckPeriodStart")

    public static func priority(_ number: Int) -> StorageKeys {
        return StorageKeys("priority\(number)")
    }

    public static func priorityUUID(_ number: Int) -> StorageKeys {
        return StorageKeys("priorityUUID\(number)")
    }

    public static func compassCheckStepIsEnabledKey(_ stepId: String) -> StorageKeys {
        return StorageKeys("compassCheck.step.\(stepId)")
    }

    public static let notificationsEnabled = StorageKeys("notificationsEnabled")

    public static let autoCompassCheckEnabled = StorageKeys("autoCompassCheckEnabled")

    public static let targetCalendarIdentifier = StorageKeys("targetCalendarIdentifier")

    public static let selectedQuadrant = StorageKeys("selectedQuadrant")

    public static let shortIdPrefix = StorageKeys("shortIdPrefix")
}

public protocol KeyValueStorage {
    func int(forKey key: StorageKeys) -> Int
    func set(_ value: Int, forKey key: StorageKeys)

    func string(forKey key: StorageKeys) -> String?
    func set(_ aString: String?, forKey key: StorageKeys)

    func bool(forKey key: StorageKeys, default defaultValue: Bool) -> Bool
    func set(_ value: Bool, forKey key: StorageKeys)

    func observeExternalChanges(_ handler: @escaping @MainActor @Sendable () -> Void)
}

extension KeyValueStorage {
    public func string(forKey key: StorageKeys, defaultValue: String) -> String {
        return string(forKey: key) ?? defaultValue
    }

    public func date(forKey key: StorageKeys) -> Date? {
        return string(forKey: key).flatMap(CloudDate.date(from:))
    }

    public func set(_ aDate: Date, forKey key: StorageKeys) {
        set(CloudDate.string(from: aDate), forKey: key)
    }
}

// Wrapper class to avoid infinite recursion
public class CloudKeyValueStore: KeyValueStorage {
    private let store: NSUbiquitousKeyValueStore
    private var observers: [NSObjectProtocol] = []

    public init(store: NSUbiquitousKeyValueStore) {
        self.store = store
    }

    deinit {
        observers.forEach(NotificationCenter.default.removeObserver)
    }

    public func observeExternalChanges(_ handler: @escaping @MainActor @Sendable () -> Void) {
        observers.append(
            NotificationCenter.default.addObserver(
                forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: store, queue: .main
            ) { _ in
                MainActor.assumeIsolated(handler)
            })
    }

    public func int(forKey key: StorageKeys) -> Int {
        return Int(store.longLong(forKey: key.id))
    }

    public func set(_ value: Int, forKey key: StorageKeys) {
        store.set(Int64(value), forKey: key.id)
    }

    public func string(forKey key: StorageKeys) -> String? {
        return store.string(forKey: key.id)
    }

    public func set(_ aString: String?, forKey key: StorageKeys) {
        store.set(aString, forKey: key.id)
    }

    public func bool(forKey key: StorageKeys, default defaultValue: Bool) -> Bool {
        return store.object(forKey: key.id) as? Bool ?? defaultValue
    }

    public func set(_ value: Bool, forKey key: StorageKeys) {
        store.set(value, forKey: key.id)
    }
}

@MainActor
@Observable
final public class CloudPreferences {
    var store: KeyValueStorage
    let timeProvider: TimeProvider
    /// What `lastCompassCheck` returns until the first Compass Check.
    private let launchTime: Date
    /// Called after another device changed any preference, never for changes made on this device.
    public var onExternalChange: (() -> Void)?
    /// Called after a value the widgets show changed, on this device or another one.
    public var onWidgetDataChange: (() -> Void)?
    /// Called after the check time, auto-open or reminders changed on this device.
    public var onCheckScheduleChange: (() -> Void)?

    // Cached because @Observable can't see changes inside the store
    private var _daysOfCompassCheck: Int = 0
    private var _longestStreak: Int = 0
    private var _lastCompassCheck: Date?
    private var _expiryAfter: Int = 30
    private var _compassCheckStepToggles: [String: Bool] = [:]

    private static let minimumExpiryAfter = 9
    private static let defaultExpiryAfter = 30

    public init(store: KeyValueStorage, timeProvider: TimeProvider = RealTimeProvider()) {
        self.store = store
        self.timeProvider = timeProvider

        self._daysOfCompassCheck = store.int(forKey: StorageKeys.daysOfCompassCheck)
        self._longestStreak = store.int(forKey: StorageKeys.longestStreak)
        self._lastCompassCheck = Self.storedLastCompassCheck(in: store)
        self.launchTime = timeProvider.now
        self._expiryAfter = Self.storedExpiryAfter(in: store)

        store.observeExternalChanges { [weak self] in
            self?.refreshFromStore()
        }
    }

    /// Nil when there never was a Compass Check. A date that can't be read counts as long ago,
    /// because treating it as today would silently stop all reminders.
    private static func storedLastCompassCheck(in store: KeyValueStorage) -> Date? {
        guard store.string(forKey: StorageKeys.lastCompassCheckString) != nil else { return nil }
        return store.date(forKey: StorageKeys.lastCompassCheckString) ?? .distantPast
    }

    /// Falls back to the default for missing values: an expiry of 0 days would send every task to the graveyard.
    private static func storedExpiryAfter(in store: KeyValueStorage) -> Int {
        let stored = store.int(forKey: StorageKeys.expiryAfter)
        return stored < minimumExpiryAfter ? defaultExpiryAfter : stored
    }

    public convenience init(testData: Bool, timeProvider: TimeProvider) {
        if testData {
            self.init(store: TestPreferences(), timeProvider: timeProvider)
        } else {
            self.init(
                store: CloudKeyValueStore(store: NSUbiquitousKeyValueStore.default), timeProvider: timeProvider)

            if store.string(forKey: StorageKeys.lastCompassCheckString) == nil {
                store.set(18, forKey: StorageKeys.compassCheckTimeHour)
                store.set(0, forKey: StorageKeys.compassCheckTimeMinute)
            }
        }
    }

    /// A device that hasn't received the streak from iCloud yet starts again at 1. Whichever of the two values
    /// then replaces the other, this keeps the streak going and the latest check recorded.
    private func mergeStreakIntoStore() {
        guard let localDate = _lastCompassCheck, let syncedDate = Self.storedLastCompassCheck(in: store) else { return }
        let local = (date: localDate, streak: _daysOfCompassCheck)
        let synced = (date: syncedDate, streak: store.int(forKey: StorageKeys.daysOfCompassCheck))
        let localIsLater = localDate > syncedDate
        let (earlier, later) = localIsLater ? (synced, local) : (local, synced)

        let periodsApart =
            timeProvider.calendar.dateComponents(
                [.day], from: timeProvider.beginOfReviewWindow(for: earlier.date),
                to: timeProvider.beginOfReviewWindow(for: later.date)
            ).day ?? .max
        let streak = periodsApart <= 1 ? max(earlier.streak + periodsApart, later.streak) : later.streak

        // Writing only what iCloud lacks keeps two devices from answering each other forever
        let isLocalCheckMissing = localIsLater && periodsApart != 0
        guard isLocalCheckMissing || streak > synced.streak else { return }
        saveStreak(streak, lastCheck: later.date)
    }

    private func saveStreak(_ streak: Int, lastCheck: Date) {
        _daysOfCompassCheck = streak
        _lastCompassCheck = lastCheck
        store.set(streak, forKey: StorageKeys.daysOfCompassCheck)
        store.set(lastCheck, forKey: StorageKeys.lastCompassCheckString)
        if streak > longestStreak {
            longestStreak = streak
        }
    }

    /// A broken or never started streak reads as 0, so it restarts at 1.
    public func recordCompassCheck() {
        guard !didCompassCheckToday else { return }
        saveStreak(daysOfCompassCheck + 1, lastCheck: timeProvider.now)
        onWidgetDataChange?()
    }

    /// iCloud replaces the value, also with a lower one from a device that didn't know the record yet.
    private func mergeLongestStreak() {
        let synced = store.int(forKey: StorageKeys.longestStreak)
        if synced < _longestStreak {
            store.set(_longestStreak, forKey: StorageKeys.longestStreak)
        } else {
            _longestStreak = synced
        }
    }

    private func refreshFromStore() {
        mergeLongestStreak()
        mergeStreakIntoStore()
        _daysOfCompassCheck = store.int(forKey: StorageKeys.daysOfCompassCheck)
        if let date = Self.storedLastCompassCheck(in: store) {
            _lastCompassCheck = date
        }
        _expiryAfter = Self.storedExpiryAfter(in: store)
        _compassCheckStepToggles = [:]
        onExternalChange?()
        onWidgetDataChange?()
    }

    public var isProductionEnvironment: Bool { CKContainer.isProductionEnvironment }
}

extension CloudPreferences {

    public var daysOfCompassCheck: Int {
        get {
            let result = isStreakBroken ? 0 : _daysOfCompassCheck
            return result
        }
        set {
            _daysOfCompassCheck = newValue
            store.set(newValue, forKey: StorageKeys.daysOfCompassCheck)
            onWidgetDataChange?()
        }
    }

    public var nextCompassCheckTime: Date {
        var result = compassCheckTime
        if result < timeProvider.now {
            result = timeProvider.addADay(result)
        }
        return result
    }

    public var firstCompassCheckTimeOfNextPeriod: Date {
        let periodEnd = timeProvider.getCompassCheckInterval().end
        // nextDate only looks at later dates, but a check at the very start of the period counts.
        return timeProvider.calendar.nextDate(
            after: periodEnd.addingTimeInterval(-1), matching: compassCheckTimeComponents, matchingPolicy: .nextTime)
            ?? periodEnd
    }

    public var hasDoneCompassCheck: Bool {
        return _lastCompassCheck != nil
    }

    public var didCompassCheckToday: Bool {
        guard let _lastCompassCheck else { return false }
        return timeProvider.getCompassCheckInterval().contains(_lastCompassCheck)
    }

    private var didCompassCheckLastInterval: Bool {
        guard let _lastCompassCheck else { return false }
        let currentInterval = timeProvider.getCompassCheckInterval()

        let previousIntervalStart =
            timeProvider.calendar.date(byAdding: .day, value: -1, to: currentInterval.start) ?? currentInterval.start
        let previousInterval = DateInterval(start: previousIntervalStart, end: currentInterval.start)

        return previousInterval.contains(_lastCompassCheck)
    }

    public var isStreakActive: Bool {
        return didCompassCheckToday || didCompassCheckLastInterval
    }

    public var isStreakBroken: Bool {
        let isActive = isStreakActive
        return !isActive
    }

    public var compassCheckTime: Date {
        get {
            access(keyPath: \.compassCheckTime)
            let compassCheckTimeHour = self.store.int(forKey: StorageKeys.compassCheckTimeHour)
            let compassCheckTimeMinute = self.store.int(forKey: StorageKeys.compassCheckTimeMinute)
            return timeProvider.todayAt(hour: compassCheckTimeHour, min: compassCheckTimeMinute)
        }
        set {
            let hour = timeProvider.hour(of: newValue)
            let minute = timeProvider.minute(of: newValue)
            let stored = compassCheckTimeComponents
            guard hour != stored.hour || minute != stored.minute else { return }
            withMutation(keyPath: \.compassCheckTime) {
                store.set(hour, forKey: StorageKeys.compassCheckTimeHour)
                store.set(minute, forKey: StorageKeys.compassCheckTimeMinute)
            }
            onCheckScheduleChange?()
        }
    }

    public var compassCheckTimeComponents: DateComponents {
        return DateComponents(
            calendar: timeProvider.calendar, hour: self.store.int(forKey: StorageKeys.compassCheckTimeHour),
            minute: self.store.int(forKey: StorageKeys.compassCheckTimeMinute))
    }

    public var longestStreak: Int {
        get {
            return _longestStreak
        }
        set {
            _longestStreak = newValue
            store.set(newValue, forKey: StorageKeys.longestStreak)
        }
    }

    public func resetAccentColor() {
        store.set(nil, forKey: StorageKeys.accentColorString)
    }

    public var expiryAfter: Int {
        get {
            return _expiryAfter
        }
        set {
            _expiryAfter = newValue
            store.set(newValue, forKey: StorageKeys.expiryAfter)
        }
    }

    public var expiryAfterString: String {
        return expiryAfter.description
    }

    public var lastCompassCheck: Date {
        get {
            return _lastCompassCheck ?? launchTime
        }
        set {
            _lastCompassCheck = newValue
            store.set(newValue, forKey: StorageKeys.lastCompassCheckString)
            onWidgetDataChange?()
        }
    }

    fileprivate func nrToCloudKey(nr: Int) -> StorageKeys {
        return StorageKeys.priority(nr)
    }

    public func getPriority(nr: Int) -> String {
        let key = nrToCloudKey(nr: nr)
        let value = store.string(forKey: key) ?? ""
        return value
    }

    public func getPriorityUUID(nr: Int) -> String {
        let key = StorageKeys.priorityUUID(nr)
        let value = store.string(forKey: key) ?? ""
        return value
    }

    /// Leaves unchanged values alone, because the app sets the priorities on every save.
    public func setPriorities(_ priorities: [(title: String, uuid: String)]) {
        var hasChanged = false
        for nr in 1...max(5, priorities.count) {
            let (title, uuid) = nr <= priorities.count ? priorities[nr - 1] : ("", "")
            if getPriority(nr: nr) != title {
                store.set(title, forKey: nrToCloudKey(nr: nr))
                hasChanged = true
            }
            if getPriorityUUID(nr: nr) != uuid {
                store.set(uuid, forKey: StorageKeys.priorityUUID(nr))
                hasChanged = true
            }
        }
        if hasChanged { onWidgetDataChange?() }
    }

    // MARK: - Compass Check Step Toggles

    public func isCompassCheckStepEnabled(stepId: String) -> Bool {
        if let cachedValue = _compassCheckStepToggles[stepId] {
            return cachedValue
        }

        let stepKey = StorageKeys.compassCheckStepIsEnabledKey(stepId)
        let defaultValue = getDefaultEnabledForStep(stepId: stepId)
        let storedValue = store.bool(forKey: stepKey, default: defaultValue)

        _compassCheckStepToggles[stepId] = storedValue
        return storedValue
    }

    public func setCompassCheckStepEnabled(stepId: String, enabled: Bool) {
        _compassCheckStepToggles[stepId] = enabled

        let stepKey = StorageKeys.compassCheckStepIsEnabledKey(stepId)
        store.set(enabled, forKey: stepKey)
    }

    private func getDefaultEnabledForStep(stepId: String) -> Bool {
        switch stepId {
        case "plan":
            return false  // "coming soon"
        default:
            return true
        }
    }

    // MARK: - Notifications

    public var notificationsEnabled: Bool {
        get {
            return store.bool(forKey: StorageKeys.notificationsEnabled, default: true)
        }
        set {
            guard newValue != notificationsEnabled else { return }
            store.set(newValue, forKey: StorageKeys.notificationsEnabled)
            onCheckScheduleChange?()
        }
    }

    public var autoCompassCheckEnabled: Bool {
        get {
            return store.bool(forKey: StorageKeys.autoCompassCheckEnabled, default: true)
        }
        set {
            guard newValue != autoCompassCheckEnabled else { return }
            store.set(newValue, forKey: StorageKeys.autoCompassCheckEnabled)
            onCheckScheduleChange?()
        }
    }

    // MARK: - Calendar Integration

    public var targetCalendarId: String? {
        get {
            return store.string(forKey: StorageKeys.targetCalendarIdentifier)
        }
        set {
            store.set(newValue, forKey: StorageKeys.targetCalendarIdentifier)
        }
    }

    // MARK: - Compass Check Progress Persistence

    public var currentCompassCheckStepId: String? {
        get {
            return store.string(forKey: StorageKeys.currentCompassCheckStepId)
        }
        set {
            store.set(newValue, forKey: StorageKeys.currentCompassCheckStepId)
        }
    }

    public var currentCompassCheckPeriodStart: Date? {
        get {
            return store.date(forKey: StorageKeys.currentCompassCheckPeriodStart)
        }
        set {
            if let date = newValue {
                store.set(date, forKey: StorageKeys.currentCompassCheckPeriodStart)
            } else {
                store.set(nil as String?, forKey: StorageKeys.currentCompassCheckPeriodStart)
            }
        }
    }

    public var compassCheckStepIdInCurrentPeriod: String? {
        guard let periodStart = currentCompassCheckPeriodStart,
            timeProvider.getCompassCheckInterval().contains(periodStart)
        else { return nil }
        return currentCompassCheckStepId
    }

    public func clearCompassCheckProgress() {
        currentCompassCheckStepId = nil
        currentCompassCheckPeriodStart = nil
    }

    // MARK: - Get me a Task Widget Support

    public func getSelectedQuadrant() -> String? {
        return store.string(forKey: StorageKeys.selectedQuadrant)
    }

    public func setSelectedQuadrant(_ quadrant: String) {
        store.set(quadrant, forKey: StorageKeys.selectedQuadrant)
    }

    public func clearSelectedQuadrant() {
        store.set(nil, forKey: StorageKeys.selectedQuadrant)
    }

    // MARK: - Short ID Prefix

    public var shortIdPrefix: String {
        get {
            return store.string(forKey: StorageKeys.shortIdPrefix) ?? ShortIdHelper.defaultPrefix
        }
        set {
            let validated = ShortIdHelper.validatePrefix(newValue)
            store.set(validated, forKey: StorageKeys.shortIdPrefix)
        }
    }

}

public class TestPreferences: KeyValueStorage {

    var values: [String: String]
    private var externalChangeHandlers: [@MainActor @Sendable () -> Void] = []

    public init(values: [String: String] = [:]) {
        self.values = values
    }

    public func observeExternalChanges(_ handler: @escaping @MainActor @Sendable () -> Void) {
        externalChangeHandlers.append(handler)
    }

    @MainActor
    func simulateExternalChange() {
        externalChangeHandlers.forEach { $0() }
    }

    public func int(forKey key: StorageKeys) -> Int {
        return Int(values[key.id] ?? "0") ?? 0
    }

    public func set(_ value: Int, forKey key: StorageKeys) {
        values[key.id] = String(value)
    }

    public func string(forKey key: StorageKeys) -> String? {
        return values[key.id]
    }

    public func set(_ aString: String?, forKey key: StorageKeys) {
        values[key.id] = aString
    }

    public func bool(forKey key: StorageKeys, default defaultValue: Bool) -> Bool {
        guard let value = values[key.id] else { return defaultValue }
        return value == "true"
    }

    public func set(_ value: Bool, forKey key: StorageKeys) {
        values[key.id] = value ? "true" : "false"
    }
}

extension CKContainer {

    public static var isProductionEnvironment: Bool {
        let container = CKContainer.default()
        if let containerID = container.value(forKey: "containerID") as? NSObject {
            return containerID.description.contains("Production")
        }
        return false
    }
}

@MainActor
public func dummyPreferences() -> CloudPreferences {
    let store = TestPreferences()
    let result = CloudPreferences(store: store, timeProvider: RealTimeProvider())
    result.daysOfCompassCheck = 42
    result.lastCompassCheck = RealTimeProvider().now
    store.set(18, forKey: StorageKeys.compassCheckTimeHour)
    store.set(00, forKey: StorageKeys.compassCheckTimeMinute)
    return result
}
