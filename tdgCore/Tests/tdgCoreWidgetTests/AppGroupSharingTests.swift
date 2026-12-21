import Foundation
import Testing

@testable import tdgCoreWidget

@MainActor
struct AppGroupSharingTests {
    private let folder: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    @Test func missingCopyIsNil() {
        #expect(PreferencesFile(folder: folder).read() == nil)
    }

    @Test func copyHoldsExistingPreferences() throws {
        let store = TestPreferences()
        store.set(12, forKey: .daysOfCompassCheck)
        let file = PreferencesFile(folder: folder)

        _ = MirroredKeyValueStore(store: store, file: file)

        #expect(try #require(file.read()).int(forKey: .daysOfCompassCheck) == 12)
    }

    @Test func everyChangeReachesTheCopy() throws {
        let store = TestPreferences()
        let file = PreferencesFile(folder: folder)
        let preferences = CloudPreferences(store: MirroredKeyValueStore(store: store, file: file))

        preferences.notificationsEnabled = false
        preferences.shortIdPrefix = "HOME"
        preferences.expiryAfter = 60

        let copy = CloudPreferences(store: try #require(file.read()))
        #expect(copy.notificationsEnabled == false)
        #expect(copy.shortIdPrefix == "HOME")
        #expect(copy.expiryAfter == 60)
        #expect(store.string(forKey: .shortIdPrefix) == "HOME")
    }

    @Test func changesFromOtherDevicesReachTheCopy() throws {
        let store = TestPreferences()
        let file = PreferencesFile(folder: folder)
        let mirrored = MirroredKeyValueStore(store: store, file: file)

        store.set("WORK", forKey: .shortIdPrefix)
        mirrored.updateFile()

        #expect(try #require(file.read()).string(forKey: .shortIdPrefix) == "WORK")
    }

    @Test func missingPreferencesStayMissing() throws {
        let file = PreferencesFile(folder: folder)
        _ = MirroredKeyValueStore(store: TestPreferences(), file: file)

        #expect(try #require(file.read()).string(forKey: .lastCompassCheckString) == nil)
    }

    @Test func prioritySignalIsReceivedOnce() {
        let signal = PriorityChangeSignal(folder: folder)
        #expect(!signal.receive())

        signal.send()

        #expect(signal.receive())
        #expect(!signal.receive())
    }
}
