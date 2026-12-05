import SwiftUI

struct DashboardView: View {
    @Environment(BLEManager.self) private var ble
    @Environment(UsageStore.self) private var usageStore
    @Environment(\.colorScheme) private var scheme

    @State private var isScannerPresented = false

    private var mascotMood: AnimeMascotView.Mood {
        if !ble.connectionState.isActive { return .sleeping }
        if ble.isFindingDevice { return .finding }
        if ble.isDeviceLocked { return .locked }
        if let bat = ble.batteryLevel, bat <= 20 { return .lowBattery }
        return .happy
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ACGCanvasBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        heroMascotCard

                        if ble.connectionState.isActive {
                            statsBentoGrid
                            quickActionsCard
                            hardwareSpecsCard
                        } else {
                            emptyConnectCard
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
                .refreshable {
                    await ble.refreshAll()
                }
            }
            .navigationTitle("IQOS-Next")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        isScannerPresented = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "dot.radiowaves.left.and.right")
                            Text("设备")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(ACGTheme.sakura)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if ble.connectionState.isActive {
                        Button {
                            Task { await ble.refreshAll() }
                        } label: {
                            if ble.isBusy {
                                ProgressView()
                            } else {
                                Image(systemName: "arrow.clockwise.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(ACGTheme.sky)
                            }
                        }
                        .disabled(ble.isBusy)
                    }
                }
            }
            .sheet(isPresented: $isScannerPresented) {
                ScannerSheetView()
            }
            .alert(
                "连接小贴士",
                isPresented: Binding(
                    get: { ble.lastErrorMessage != nil },
                    set: { if !$0 { ble.lastErrorMessage = nil } }
                )
            ) {
                Button("知道啦", role: .cancel) {}
            } message: {
                Text(ble.lastErrorMessage ?? "")
            }
        }
    }

    // MARK: - Hero Mascot Card

    private var heroMascotCard: some View {
        ACGCard(accent: mascotMood.accentColor, padding: 16) {
            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    AnimeMascotView(mood: mascotMood)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            ACGBadge(
                                text: ble.connectionState.isActive ? "ONLINE" : "SLEEP",
                                icon: ble.connectionState.isActive ? "circle.fill" : "moon.fill",
                                color: ble.connectionState.isActive ? ACGTheme.mint : ACGTheme.lavender
                            )
                            if let rssi = ble.rssi, ble.connectionState.isActive {
                                ACGBadge(text: "\(rssi) dBm", color: ACGTheme.sky)
                            }
                        }

                        Text(ble.deviceName)
                            .font(.system(size: 18, weight: .heavy, design: .rounded))
                            .lineLimit(1)

                        // Cute speech bubble
                        Text(mascotMood.speechText)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(ACGTheme.subtleSurface(scheme), in: Capsule())
                    }

                    Spacer(minLength: 0)
                }

                // Battery bar or Connect CTA
                if ble.connectionState.isActive {
                    VStack(spacing: 6) {
                        HStack {
                            Label("元气电量", systemImage: "bolt.fill")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(ACGTheme.mint)
                            Spacer()
                            Text(ble.batteryLevel.map { "\($0)%" } ?? "读取中…")
                                .font(.system(size: 14, weight: .heavy, design: .rounded))
                                .foregroundStyle(.primary)
                        }

                        GeometryReader { geo in
                            let ratio = CGFloat(ble.batteryLevel ?? 0) / 100.0
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(ACGTheme.subtleSurface(scheme))
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: (ble.batteryLevel ?? 100) <= 20
                                                ? [ACGTheme.coral, ACGTheme.peach]
                                                : [ACGTheme.mint, ACGTheme.sky],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(12, geo.size.width * ratio))
                            }
                        }
                        .frame(height: 10)
                    }
                } else {
                    ACGActionButton(
                        title: "扫描并唤醒设备",
                        icon: "sparkles",
                        color: ACGTheme.sakura,
                        isFilled: true
                    ) {
                        isScannerPresented = true
                    }
                }
            }
        }
    }

    // MARK: - 2x2 Bento Stats

    private var statsBentoGrid: some View {
        VStack(spacing: 10) {
            ACGSectionHeader(title: "元气状态板", icon: "star.fill", color: ACGTheme.sakura)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ACGBentoStatCard(
                    title: "今日已抽",
                    value: "\(usageStore.todayCount)",
                    unit: "支",
                    subtitle: "本地自动增量",
                    icon: "flame.fill",
                    color: ACGTheme.sakura
                )

                ACGBentoStatCard(
                    title: "电芯电压",
                    value: ble.diagnostics.batteryVoltage.map { String(format: "%.2f", $0) } ?? "—",
                    unit: "V",
                    subtitle: "原始电芯读数",
                    icon: "bolt.heart.fill",
                    color: ACGTheme.mint
                )

                ACGBentoStatCard(
                    title: "累计总次数",
                    value: ble.diagnostics.totalSmokingCount.map(String.init) ?? "—",
                    unit: "次",
                    subtitle: "芯片底层计数",
                    icon: "sparkles",
                    color: ACGTheme.lavender
                )

                ACGBentoStatCard(
                    title: "陪伴天数",
                    value: ble.diagnostics.daysUsed.map(String.init) ?? "—",
                    unit: "天",
                    subtitle: ble.lastSyncedAt.map { "同步 \($0.formatted(date: .omitted, time: .shortened))" } ?? "刚刚同步",
                    icon: "calendar",
                    color: ACGTheme.sky
                )
            }
        }
    }

    // MARK: - Quick Actions

    private var quickActionsCard: some View {
        VStack(spacing: 10) {
            ACGSectionHeader(title: "快捷指令", icon: "bolt.fill", color: ACGTheme.sky)

            HStack(spacing: 12) {
                ACGActionButton(
                    title: ble.isFindingDevice ? "停止呼叫" : "呼叫设备",
                    icon: ble.isFindingDevice ? "waveform.slash" : "iphone.radiowaves.left.and.right",
                    color: ble.isFindingDevice ? ACGTheme.peach : ACGTheme.sky,
                    isFilled: ble.isFindingDevice
                ) {
                    Task { await ble.toggleFindDevice() }
                }

                ACGActionButton(
                    title: ble.isDeviceLocked ? "点击解锁" : "一键锁机",
                    icon: ble.isDeviceLocked ? "lock.open.fill" : "lock.fill",
                    color: ble.isDeviceLocked ? ACGTheme.mint : ACGTheme.coral,
                    isFilled: ble.isDeviceLocked
                ) {
                    Task { await ble.setDeviceLocked(!ble.isDeviceLocked) }
                }
            }
        }
    }

    // MARK: - Hardware Specs

    private var hardwareSpecsCard: some View {
        VStack(spacing: 10) {
            ACGSectionHeader(title: "档案卡", icon: "cpu", color: ACGTheme.lavender)

            ACGCard(padding: 14) {
                VStack(spacing: 10) {
                    specRow(label: "机型档案", value: ble.deviceModel.rawValue)
                    if let fw = ble.stickFirmware {
                        Divider()
                        specRow(label: "主杆固件", value: fw.description)
                    }
                    if let holderFw = ble.holderFirmware {
                        Divider()
                        specRow(label: "充电盒固件", value: holderFw.description)
                    }
                    if let pn = ble.stickProductNumber {
                        Divider()
                        specRow(label: "主杆编号", value: pn)
                    }
                    if let holderPn = ble.holderProductNumber {
                        Divider()
                        specRow(label: "充电盒编号", value: holderPn)
                    }
                    if let sn = ble.deviceInfo.serialNumber {
                        Divider()
                        specRow(label: "序列号", value: sn)
                    }

                    Divider()

                    Button(role: .destructive) {
                        ble.disconnect()
                    } label: {
                        HStack {
                            Spacer()
                            Label("断开当前连接", systemImage: "eject.fill")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(ACGTheme.coral)
                            Spacer()
                        }
                        .padding(.top, 2)
                    }
                }
            }
        }
    }

    private func specRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .textSelection(.enabled)
        }
    }

    // MARK: - Disconnected State

    private var emptyConnectCard: some View {
        ACGCard(accent: ACGTheme.lavender) {
            VStack(spacing: 12) {
                Text("还没有绑定小伙伴哦")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                Text("打开手机蓝牙并靠近 IQOS 设备即可自动发现；如果手头暂时没带机器，也可以先进入模拟模式逛一圈~")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                ACGActionButton(
                    title: "体验模拟设备 (ILUMA i PRIME)",
                    icon: "wand.and.stars",
                    color: ACGTheme.lavender,
                    isFilled: false
                ) {
                    ble.connectDemoDevice()
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
    }
}

private struct ACGBentoStatCard: View {
    let title: String
    let value: String
    let unit: String
    let subtitle: String
    let icon: String
    let color: Color

    var body: some View {
        ACGCard(accent: color, padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(color, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    Spacer()
                    Text(title)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(value)
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundStyle(.primary)
                    Text(unit)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(color)
                }

                Text(subtitle)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }
}
