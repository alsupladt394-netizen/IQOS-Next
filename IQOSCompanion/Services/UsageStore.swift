import Foundation
import Observation

@MainActor
@Observable
final class UsageStore {
    private(set) var recordsByDate: [String: Int] = [:]
    private(set) var lastObservedTotalCount: Int?

    private enum Keys {
        static let records = "iqos.usage.recordsByDate"
        static let lastTotal = "iqos.usage.lastObservedTotalCount"
    }

    private var defaults: UserDefaults {
        UserDefaults(suiteName: SharedStore.appGroupID) ?? .standard
    }

    init() {
        load()
    }

    // MARK: - Recording

    /// Compute delta from hardware lifetime puff/stick counter and add to today's count.
    func recordObservedTotalCount(_ newTotal: Int) {
        defer {
            lastObservedTotalCount = newTotal
            save()
        }

        guard let previous = lastObservedTotalCount else {
            return
        }

        let delta = newTotal - previous
        if delta > 0 && delta <= 100 {
            let todayKey = DailyUsageRecord.key(for: Date())
            recordsByDate[todayKey, default: 0] += delta
        }
    }

    func incrementToday(by amount: Int = 1) {
        let todayKey = DailyUsageRecord.key(for: Date())
        recordsByDate[todayKey] = max(0, (recordsByDate[todayKey] ?? 0) + amount)
        save()
    }

    func setCount(_ count: Int, for date: Date) {
        let key = DailyUsageRecord.key(for: date)
        if count <= 0 {
            recordsByDate.removeValue(forKey: key)
        } else {
            recordsByDate[key] = count
        }
        save()
    }

    func clearAll() {
        recordsByDate.removeAll()
        lastObservedTotalCount = nil
        save()
    }

    /// Populate sample 14-day history only when empty (for Demo Mode).
    func seedDemoDataIfNeeded(totalCount: Int) {
        guard recordsByDate.isEmpty else { return }
        let calendar = Calendar.current
        let sampleCounts = [9, 12, 8, 11, 14, 7, 10, 13, 9, 6, 11, 10, 8, 5]
        for (offset, value) in sampleCounts.reversed().enumerated() {
            if let day = calendar.date(byAdding: .day, value: -offset, to: Date()) {
                recordsByDate[DailyUsageRecord.key(for: day)] = value
            }
        }
        lastObservedTotalCount = totalCount
        save()
    }

    // MARK: - Queries

    var todayCount: Int {
        recordsByDate[DailyUsageRecord.key(for: Date())] ?? 0
    }

    func lastNDays(_ days: Int) -> [DailyUsageRecord] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<days).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let key = DailyUsageRecord.key(for: date)
            return DailyUsageRecord(dateKey: key, count: recordsByDate[key] ?? 0)
        }
    }

    func records(inMonthOf referenceDate: Date) -> [DailyUsageRecord] {
        let calendar = Calendar.current
        guard let monthInterval = calendar.dateInterval(of: .month, for: referenceDate) else {
            return []
        }
        return recordsByDate
            .compactMap { key, count -> DailyUsageRecord? in
                guard let date = DailyUsageRecord.keyFormatter.date(from: key),
                      monthInterval.contains(date) else { return nil }
                return DailyUsageRecord(dateKey: key, count: count)
            }
            .sorted { $0.dateKey > $1.dateKey }
    }

    func monthTotal(for referenceDate: Date) -> Int {
        records(inMonthOf: referenceDate).reduce(0) { $0 + $1.count }
    }

    func monthDailyAverage(for referenceDate: Date) -> Double {
        let items = records(inMonthOf: referenceDate).filter { $0.count > 0 }
        guard !items.isEmpty else { return 0 }
        let sum = items.reduce(0) { $0 + $1.count }
        return Double(sum) / Double(items.count)
    }

    func monthBestDay(for referenceDate: Date) -> DailyUsageRecord? {
        records(inMonthOf: referenceDate).filter { $0.count > 0 }.min(by: { $0.count < $1.count })
    }

    // MARK: - Persistence

    private func load() {
        if let data = defaults.data(forKey: Keys.records),
           let decoded = try? JSONDecoder().decode([String: Int].self, from: data) {
            recordsByDate = decoded
        }
        if defaults.object(forKey: Keys.lastTotal) != nil {
            lastObservedTotalCount = defaults.integer(forKey: Keys.lastTotal)
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(recordsByDate) {
            defaults.set(data, forKey: Keys.records)
        }
        if let lastObservedTotalCount {
            defaults.set(lastObservedTotalCount, forKey: Keys.lastTotal)
        } else {
            defaults.removeObject(forKey: Keys.lastTotal)
        }
    }
}
