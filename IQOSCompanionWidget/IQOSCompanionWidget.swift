import SwiftUI
import WidgetKit

struct IQOSWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: SharedDeviceSnapshot
}

struct IQOSWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> IQOSWidgetEntry {
        IQOSWidgetEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (IQOSWidgetEntry) -> Void) {
        let snapshot = SharedStore.loadSnapshot() ?? .placeholder
        completion(IQOSWidgetEntry(date: Date(), snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<IQOSWidgetEntry>) -> Void) {
        let snapshot = SharedStore.loadSnapshot() ?? SharedDeviceSnapshot(
            deviceName: "等待唤醒",
            modelName: "点我连接 IQOS",
            batteryLevel: nil,
            todayCount: 0,
            totalCount: nil,
            batteryVoltage: nil,
            isConnected: false,
            updatedAt: Date()
        )
        let entry = IQOSWidgetEntry(date: Date(), snapshot: snapshot)
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

struct IQOSWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: IQOSWidgetEntry

    private let sakura = Color(red: 1.00, green: 0.42, blue: 0.62)
    private let sky = Color(red: 0.28, green: 0.76, blue: 0.96)
    private let mint = Color(red: 0.22, green: 0.83, blue: 0.65)
    private let peach = Color(red: 1.00, green: 0.66, blue: 0.30)

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        default:
            mediumView
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 4) {
                    Circle()
                        .fill(entry.snapshot.isConnected ? mint : Color.secondary.opacity(0.4))
                        .frame(width: 7, height: 7)
                    Text(entry.snapshot.isConnected ? "ON" : "ZZZ")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundStyle(entry.snapshot.isConnected ? mint : .secondary)
                }
                Spacer()
                if let battery = entry.snapshot.batteryLevel {
                    Text("\(battery)%")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundStyle(battery <= 20 ? peach : sky)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background((battery <= 20 ? peach : sky).opacity(0.16), in: Capsule())
                }
            }

            Spacer()

            VStack(alignment: .leading, spacing: 1) {
                Text("今日元气")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(entry.snapshot.todayCount)")
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .foregroundStyle(sakura)
                    Text("支")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }

            Text(entry.snapshot.modelName)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [sakura.opacity(0.12), sky.opacity(0.10)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var mediumView: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(sakura)
                    Text(entry.snapshot.modelName)
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .lineLimit(1)
                }

                Spacer()

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(entry.snapshot.todayCount)")
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .foregroundStyle(sakura)
                    Text("今日支数")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                Text("同步 \(entry.snapshot.updatedAt.formatted(date: .omitted, time: .shortened))")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 10) {
                if let battery = entry.snapshot.batteryLevel {
                    Gauge(value: Double(battery), in: 0...100) {
                        Image(systemName: "bolt.fill")
                    } currentValueLabel: {
                        Text("\(battery)%")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                    }
                    .gaugeStyle(.accessoryCircular)
                    .tint(battery <= 20 ? peach : mint)
                } else {
                    Image(systemName: "moon.zzz.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }

                if let total = entry.snapshot.totalCount {
                    Text("累计 \(total) 次")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(sky)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(sky.opacity(0.14), in: Capsule())
                }
            }
        }
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [sakura.opacity(0.12), sky.opacity(0.10)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

@main
struct IQOSCompanionWidget: Widget {
    let kind: String = "IQOSCompanionWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: IQOSWidgetProvider()) { entry in
            IQOSWidgetView(entry: entry)
        }
        .configurationDisplayName("IQOS-Next")
        .description("在主屏幕查看元气电量与今日使用节奏。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
