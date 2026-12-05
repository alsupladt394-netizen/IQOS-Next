import Foundation

/// Lightweight device snapshot shared between the main app and WidgetKit extension.
struct SharedDeviceSnapshot: Codable, Equatable, Sendable {
    var deviceName: String
    var modelName: String
    var batteryLevel: Int?
    var todayCount: Int
    var totalCount: Int?
    var batteryVoltage: Float?
    var isConnected: Bool
    var updatedAt: Date

    static let placeholder = SharedDeviceSnapshot(
        deviceName: "IQOS ILUMA i",
        modelName: "IQOS ILUMA i",
        batteryLevel: 82,
        todayCount: 6,
        totalCount: 368,
        batteryVoltage: 4.05,
        isConnected: true,
        updatedAt: Date()
    )
}

enum SharedStore {
    static let appGroupID = "group.com.iqoscompanion.shared"
    private static let snapshotKey = "iqos.shared.snapshot"

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    static func saveSnapshot(_ snapshot: SharedDeviceSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: snapshotKey)
    }

    static func loadSnapshot() -> SharedDeviceSnapshot? {
        guard let data = defaults.data(forKey: snapshotKey),
              let snapshot = try? JSONDecoder().decode(SharedDeviceSnapshot.self, from: data) else {
            return nil
        }
        return snapshot
    }
}
