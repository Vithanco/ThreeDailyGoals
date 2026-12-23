struct CheckSchedule: Equatable {
    let hour: Int
    let minute: Int
    let opensByItself: Bool
    let sendsReminders: Bool

    init(storedIn store: KeyValueStorage) {
        hour = store.int(forKey: .compassCheckTimeHour) ?? 18
        minute = store.int(forKey: .compassCheckTimeMinute) ?? 0
        opensByItself = store.bool(forKey: .autoCompassCheckEnabled) ?? true
        sendsReminders = store.bool(forKey: .notificationsEnabled) ?? true
    }
}
