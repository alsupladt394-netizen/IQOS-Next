import Foundation

struct DailyUsageRecord: Identifiable, Codable, Equatable, Sendable {
    /// Day key formatted as `yyyy-MM-dd` in local calendar.
    let dateKey: String
    var count: Int

    var id: String { dateKey }

    var date: Date {
        Self.keyFormatter.date(from: dateKey) ?? Date()
    }

    static let keyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static func key(for date: Date) -> String {
        keyFormatter.string(from: date)
    }
}
