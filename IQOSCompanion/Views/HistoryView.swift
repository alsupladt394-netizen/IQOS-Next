import Charts
import SwiftUI

struct HistoryView: View {
    @Environment(UsageStore.self) private var usageStore
    @Environment(\.colorScheme) private var scheme

    @State private var chartRangeDays = 7
    @State private var selectedMonth = Date()

    private var chartRecords: [DailyUsageRecord] {
        usageStore.lastNDays(chartRangeDays)
    }

    private var monthRecords: [DailyUsageRecord] {
        usageStore.records(inMonthOf: selectedMonth)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ACGCanvasBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        trendChartCard
                        monthAchievementCard
                        dailyDiarySection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("元气日记")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            usageStore.incrementToday(by: 1)
                        } label: {
                            Label("今日 +1", systemImage: "plus.circle.fill")
                        }
                        Button {
                            usageStore.incrementToday(by: -1)
                        } label: {
                            Label("今日 -1", systemImage: "minus.circle.fill")
                        }
                        .disabled(usageStore.todayCount == 0)
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(ACGTheme.sakura)
                    }
                }
            }
        }
    }

    // MARK: - Chart Card

    private var trendChartCard: some View {
        VStack(spacing: 10) {
            ACGSectionHeader(title: "节奏趋势", icon: "chart.bar.fill", color: ACGTheme.sakura)

            ACGCard(accent: ACGTheme.sakura, padding: 16) {
                VStack(spacing: 14) {
                    HStack(spacing: 8) {
                        rangePill(title: "近 7 天", days: 7)
                        rangePill(title: "近 14 天", days: 14)
                        Spacer()
                        ACGBadge(text: "今日 \(usageStore.todayCount) 支", icon: "flame.fill", color: ACGTheme.sakura)
                    }

                    Chart(chartRecords) { record in
                        BarMark(
                            x: .value("日期", record.date, unit: .day),
                            y: .value("次数", record.count)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [ACGTheme.sakura, ACGTheme.sky],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .cornerRadius(6)
                    }
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .day, count: chartRangeDays == 7 ? 1 : 2)) { _ in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3]))
                            AxisValueLabel(format: .dateTime.month(.defaultDigits).day())
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                        }
                    }
                    .frame(height: 185)
                }
            }
        }
    }

    private func rangePill(title: String, days: Int) -> some View {
        let selected = chartRangeDays == days
        return Button {
            withAnimation(.spring(duration: 0.25)) {
                chartRangeDays = days
            }
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(selected ? .white : .secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(selected ? ACGTheme.sakura : ACGTheme.subtleSurface(scheme), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Monthly Achievements

    private var monthAchievementCard: some View {
        VStack(spacing: 10) {
            HStack {
                ACGSectionHeader(title: "月度战绩", icon: "trophy.fill", color: ACGTheme.peach)
                HStack(spacing: 12) {
                    Button { shiftMonth(by: -1) } label: {
                        Image(systemName: "chevron.left.circle.fill")
                            .foregroundStyle(ACGTheme.sky)
                    }
                    Text(selectedMonth.formatted(.dateTime.year().month()))
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                    Button { shiftMonth(by: 1) } label: {
                        Image(systemName: "chevron.right.circle.fill")
                            .foregroundStyle(ACGTheme.sky)
                    }
                }
            }

            HStack(spacing: 10) {
                miniAchievementTile(
                    title: "本月总计",
                    value: "\(usageStore.monthTotal(for: selectedMonth))",
                    unit: "支",
                    color: ACGTheme.sakura
                )
                miniAchievementTile(
                    title: "日均节奏",
                    value: String(format: "%.1f", usageStore.monthDailyAverage(for: selectedMonth)),
                    unit: "支/天",
                    color: ACGTheme.sky
                )
                miniAchievementTile(
                    title: "最自律日",
                    value: usageStore.monthBestDay(for: selectedMonth).map { "\($0.count)" } ?? "—",
                    unit: "支",
                    color: ACGTheme.mint
                )
            }
        }
    }

    private func miniAchievementTile(title: String, value: String, unit: String, color: Color) -> some View {
        ACGCard(accent: color, padding: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(value)
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                    Text(unit)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(color)
                }
            }
        }
    }

    // MARK: - Daily Records

    private var dailyDiarySection: some View {
        VStack(spacing: 10) {
            ACGSectionHeader(title: "每日记录", icon: "book.pages.fill", color: ACGTheme.lavender)

            if monthRecords.isEmpty {
                ACGCard {
                    Text("本月还没有记录，连接设备同步后会自动记账哦~")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            } else {
                let maxCount = max(monthRecords.map(\.count).max() ?? 1, 1)
                ACGCard(padding: 14) {
                    VStack(spacing: 12) {
                        ForEach(Array(monthRecords.enumerated()), id: \.element.id) { index, record in
                            if index > 0 { Divider() }
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(record.date.formatted(.dateTime.month().day().weekday(.abbreviated)))
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                    Text(record.dateKey)
                                        .font(.system(size: 11, design: .rounded))
                                        .foregroundStyle(.secondary)
                                }
                                .frame(width: 108, alignment: .leading)

                                GeometryReader { geo in
                                    let ratio = CGFloat(record.count) / CGFloat(maxCount)
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(ACGTheme.subtleSurface(scheme))
                                        Capsule()
                                            .fill(ACGTheme.sakura.opacity(0.85))
                                            .frame(width: max(8, geo.size.width * ratio))
                                    }
                                }
                                .frame(height: 8)

                                Text("\(record.count) 支")
                                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                                    .foregroundStyle(ACGTheme.sakura)
                                    .frame(width: 44, alignment: .trailing)
                            }
                        }
                    }
                }
            }
        }
    }

    private func shiftMonth(by delta: Int) {
        if let updated = Calendar.current.date(byAdding: .month, value: delta, to: selectedMonth) {
            selectedMonth = updated
        }
    }
}
