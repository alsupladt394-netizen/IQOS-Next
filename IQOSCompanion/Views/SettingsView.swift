import SwiftUI

struct SettingsView: View {
    @Environment(BLEManager.self) private var ble
    @Environment(UsageStore.self) private var usageStore
    @Environment(DebugLogger.self) private var logger
    @Environment(\.colorScheme) private var scheme

    @AppStorage("iqos.appearance") private var appearanceRaw: String = AppAppearance.system.rawValue
    @State private var showClearConfirm = false

    var body: some View {
        @Bindable var ble = ble

        NavigationStack {
            ZStack {
                ACGCanvasBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        // Theme & Appearance
                        ACGSectionHeader(title: "主题配色", icon: "paintpalette.fill", color: ACGTheme.sakura)
                        ACGCard(accent: ACGTheme.sakura, padding: 14) {
                            HStack(spacing: 8) {
                                ForEach(AppAppearance.allCases) { item in
                                    let selected = appearanceRaw == item.rawValue
                                    Button {
                                        appearanceRaw = item.rawValue
                                    } label: {
                                        Text(item.displayName)
                                            .font(.system(size: 13, weight: .bold, design: .rounded))
                                            .foregroundStyle(selected ? .white : .primary)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 10)
                                            .background(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .fill(selected ? ACGTheme.sakura : ACGTheme.subtleSurface(scheme))
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        // Connection
                        ACGSectionHeader(title: "连接习惯", icon: "antenna.radiowaves.left.and.right", color: ACGTheme.sky)
                        ACGCard(accent: ACGTheme.sky, padding: 14) {
                            Toggle(isOn: $ble.autoReconnect) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("启动时自动重连")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                    Text("打开 App 自动呼唤上次绑定的设备")
                                        .font(.system(size: 11, design: .rounded))
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .tint(ACGTheme.sky)
                        }

                        // Data & Debug
                        ACGSectionHeader(title: "工具箱", icon: "wrench.and.screwdriver.fill", color: ACGTheme.lavender)
                        ACGCard(accent: ACGTheme.lavender, padding: 14) {
                            VStack(spacing: 12) {
                                NavigationLink {
                                    DebugLogView()
                                } label: {
                                    HStack {
                                        Label("蓝牙通信日志", systemImage: "terminal.fill")
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        ACGBadge(text: "\(logger.entries.count) 条", color: ACGTheme.lavender)
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(.tertiary)
                                    }
                                }

                                Divider()

                                Button(role: .destructive) {
                                    showClearConfirm = true
                                } label: {
                                    HStack {
                                        Label("清空本地日记数据", systemImage: "trash.fill")
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .foregroundStyle(ACGTheme.coral)
                                        Spacer()
                                    }
                                }
                            }
                        }

                        // Disclaimer & Author
                        ACGSectionHeader(title: "关于 IQOS-Next", icon: "heart.fill", color: ACGTheme.mint)
                        ACGCard(accent: ACGTheme.mint, padding: 14) {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(spacing: 12) {
                                    Image("AuthorAvatar")
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 52, height: 52)
                                        .clipShape(Circle())
                                        .overlay(
                                            Circle()
                                                .strokeBorder(ACGTheme.sakura, lineWidth: 2)
                                        )

                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 6) {
                                            Text("Cc")
                                                .font(.system(size: 16, weight: .heavy, design: .rounded))
                                            ACGBadge(text: "Author", icon: "sparkle", color: ACGTheme.sakura)
                                        }

                                        if let url = URL(string: "https://github.com/alsupladt394-netizen") {
                                            Link(destination: url) {
                                                HStack(spacing: 4) {
                                                    Text("github.com/alsupladt394-netizen")
                                                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                                                        .lineLimit(1)
                                                    Image(systemName: "arrow.up.right.square.fill")
                                                        .font(.system(size: 11))
                                                }
                                                .foregroundStyle(ACGTheme.sky)
                                            }
                                        }
                                    }

                                    Spacer(minLength: 0)
                                }

                                Divider()

                                HStack {
                                    Text("IQOS-Next")
                                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                                    Spacer()
                                    ACGBadge(text: "v1.0.0", color: ACGTheme.mint)
                                }
                                Text("本项目为非官方开源本地蓝牙工具，与 Philip Morris International (PMI) 无任何隶属或授权关系。所有数据仅保存在设备本地，不上传云端。仅供已达法定成年年龄的现有设备持有者作硬件学习与个人管理使用。")
                                    .font(.system(size: 12, design: .rounded))
                                    .foregroundStyle(.secondary)
                                    .lineSpacing(3)
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("我的")
            .confirmationDialog(
                "确认清空所有本地使用记录？",
                isPresented: $showClearConfirm,
                titleVisibility: .visible
            ) {
                Button("清空记录", role: .destructive) {
                    usageStore.clearAll()
                }
                Button("取消", role: .cancel) {}
            }
        }
    }
}

private struct DebugLogView: View {
    @Environment(DebugLogger.self) private var logger
    @State private var copied = false

    var body: some View {
        ZStack {
            ACGCanvasBackground()

            List {
                if logger.entries.isEmpty {
                    Text("暂无蓝牙日志")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(logger.entries.reversed()) { entry in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                ACGBadge(text: entry.level.rawValue, color: color(for: entry.level))
                                Spacer()
                                Text(entry.timestamp.formatted(date: .omitted, time: .standard))
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            Text(entry.message)
                                .font(.caption.monospaced())
                                .textSelection(.enabled)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("蓝牙日志")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(copied ? "已复制" : "复制") {
                    UIPasteboard.general.string = logger.exportText()
                    copied = true
                    Task {
                        try? await Task.sleep(for: .seconds(1.5))
                        copied = false
                    }
                }
                .disabled(logger.entries.isEmpty)

                Button("清空", role: .destructive) {
                    logger.clear()
                }
                .disabled(logger.entries.isEmpty)
            }
        }
    }

    private func color(for level: LogEntry.Level) -> Color {
        switch level {
        case .info: return ACGTheme.sky
        case .tx: return ACGTheme.lavender
        case .rx: return ACGTheme.mint
        case .warn: return ACGTheme.peach
        case .error: return ACGTheme.coral
        }
    }
}
