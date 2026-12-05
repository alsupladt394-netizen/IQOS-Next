import SwiftUI

enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "樱花浅色"
        case .dark: return "星夜深色"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

@main
struct IQOSCompanionApp: App {
    @AppStorage("iqos.appearance") private var appearanceRaw: String = AppAppearance.system.rawValue

    @State private var logger: DebugLogger
    @State private var usageStore: UsageStore
    @State private var bleManager: BLEManager

    init() {
        let logger = DebugLogger()
        let usageStore = UsageStore()
        let bleManager = BLEManager(logger: logger, usageStore: usageStore)
        _logger = State(initialValue: logger)
        _usageStore = State(initialValue: usageStore)
        _bleManager = State(initialValue: bleManager)
    }

    private var appearance: AppAppearance {
        AppAppearance(rawValue: appearanceRaw) ?? .system
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(logger)
                .environment(usageStore)
                .environment(bleManager)
                .tint(ACGTheme.sakura)
                .preferredColorScheme(appearance.colorScheme)
        }
    }
}

private struct RootTabView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem {
                    Label("主页", systemImage: "sparkles")
                }

            ControlsView()
                .tabItem {
                    Label("调教", systemImage: "wand.and.stars")
                }

            HistoryView()
                .tabItem {
                    Label("日记", systemImage: "chart.bar.fill")
                }

            SettingsView()
                .tabItem {
                    Label("我的", systemImage: "heart.circle")
                }
        }
        .tint(ACGTheme.sakura)
    }
}
