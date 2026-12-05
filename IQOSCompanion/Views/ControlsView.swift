import SwiftUI

struct ControlsView: View {
    @Environment(BLEManager.self) private var ble
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        NavigationStack {
            ZStack {
                ACGCanvasBackground()

                if !ble.connectionState.isActive {
                    VStack(spacing: 16) {
                        AnimeMascotView(mood: .sleeping)
                        Text("先去主页唤醒设备吧~")
                            .font(.system(size: 17, weight: .heavy, design: .rounded))
                        Text("连接 IQOS 或开启模拟模式后即可调节所有硬件参数")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    .padding(24)
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            if ble.deviceModel.supports(.brightness) {
                                brightnessCard
                            }
                            if ble.deviceModel.supports(.flexBattery) {
                                batteryModeCard
                            }
                            if ble.deviceModel.supports(.flexPuff)
                                || ble.deviceModel.supports(.autoStart)
                                || ble.deviceModel.supports(.smartGesture) {
                                smartFeaturesCard
                            }
                            if ble.deviceModel.supports(.vibration) {
                                vibrationEntryCard
                            }
                            securityCard
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .padding(.bottom, 28)
                    }
                }
            }
            .navigationTitle("设备调教")
        }
    }

    // MARK: - Brightness

    private var brightnessCard: some View {
        VStack(spacing: 10) {
            ACGSectionHeader(title: "指示灯光", icon: "sun.max.fill", color: ACGTheme.peach)
            ACGCard(accent: ACGTheme.peach, padding: 14) {
                HStack(spacing: 10) {
                    ForEach(BrightnessLevel.allCases) { level in
                        let selected = ble.brightness == level
                        Button {
                            Task { await ble.setBrightness(level) }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: level == .high ? "sun.max.fill" : "moon.stars.fill")
                                Text(level.displayName)
                            }
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(selected ? .white : .primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(selected ? ACGTheme.peach : ACGTheme.subtleSurface(scheme))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - FlexBattery & Pause Mode

    private var batteryModeCard: some View {
        VStack(spacing: 10) {
            ACGSectionHeader(title: "能量模式 (ILUMA i)", icon: "bolt.batteryblock.fill", color: ACGTheme.mint)
            ACGCard(accent: ACGTheme.mint, padding: 14) {
                VStack(spacing: 12) {
                    HStack(spacing: 10) {
                        ForEach(FlexBatteryMode.allCases) { mode in
                            let selected = ble.flexBatteryMode == mode
                            Button {
                                Task { await ble.setFlexBatteryMode(mode) }
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: mode == .performance ? "flame.fill" : "leaf.fill")
                                        .font(.system(size: 16, weight: .bold))
                                    Text(mode == .performance ? "性能模式" : "节能 Eco")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                }
                                .foregroundStyle(selected ? .white : .primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(selected ? ACGTheme.mint : ACGTheme.subtleSurface(scheme))
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Text(ble.flexBatteryMode.subtitle)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Divider()

                    ACGToggleRow(
                        title: "暂停模式 (Pause Mode)",
                        subtitle: ble.flexBatteryMode == .eco ? "节能模式下不可用" : "支持中途暂停并恢复体验",
                        icon: "pause.circle.fill",
                        color: ACGTheme.sky,
                        isOn: Binding(
                            get: { ble.pauseModeEnabled },
                            set: { newValue in Task { await ble.setPauseMode(newValue) } }
                        )
                    )
                    .disabled(ble.flexBatteryMode == .eco)
                    .opacity(ble.flexBatteryMode == .eco ? 0.5 : 1)
                }
            }
        }
    }

    // MARK: - Smart Features

    private var smartFeaturesCard: some View {
        VStack(spacing: 10) {
            ACGSectionHeader(title: "智能魔法", icon: "sparkles", color: ACGTheme.sakura)
            ACGCard(accent: ACGTheme.sakura, padding: 14) {
                VStack(spacing: 12) {
                    if ble.deviceModel.supports(.flexPuff) {
                        ACGToggleRow(
                            title: "FlexPuff 自适应口数",
                            subtitle: "根据抽吸节奏智能延长口数",
                            icon: "wind",
                            color: ACGTheme.sakura,
                            isOn: Binding(
                                get: { ble.flexPuffEnabled },
                                set: { newValue in Task { await ble.setFlexPuff(newValue) } }
                            )
                        )
                    }

                    if ble.deviceModel.supports(.autoStart) {
                        Divider()
                        ACGToggleRow(
                            title: "自动加热 (Auto Start)",
                            subtitle: "插入烟弹自动开始预热",
                            icon: "flame.circle.fill",
                            color: ACGTheme.peach,
                            isOn: Binding(
                                get: { ble.autoStartEnabled },
                                set: { newValue in Task { await ble.setAutoStart(newValue) } }
                            )
                        )
                    }

                    if ble.deviceModel.supports(.smartGesture) {
                        Divider()
                        ACGToggleRow(
                            title: "智能手势 (Smart Gesture)",
                            subtitle: "抬手查看电量 / 双击反馈",
                            icon: "hand.tap.fill",
                            color: ACGTheme.lavender,
                            isOn: Binding(
                                get: { ble.smartGestureEnabled },
                                set: { newValue in Task { await ble.setSmartGesture(newValue) } }
                            )
                        )
                    }
                }
            }
        }
    }

    // MARK: - Vibration Entry

    private var vibrationEntryCard: some View {
        VStack(spacing: 10) {
            ACGSectionHeader(title: "震动反馈", icon: "iphone.radiowaves.left.and.right", color: ACGTheme.lavender)
            NavigationLink {
                VibrationSettingsView()
            } label: {
                ACGCard(accent: ACGTheme.lavender, padding: 14) {
                    HStack(spacing: 12) {
                        Image(systemName: "waveform.path.ecg")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background(ACGTheme.lavender, in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text("震动提醒细项")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(.primary)
                            Text("自定义加热、结束、充电等触觉反馈")
                                .font(.system(size: 12, design: .rounded))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        ACGBadge(text: vibrationSummary, color: ACGTheme.lavender)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Security

    private var securityCard: some View {
        VStack(spacing: 10) {
            ACGSectionHeader(title: "安全与寻回", icon: "shield.lefthalf.filled", color: ACGTheme.coral)
            HStack(spacing: 12) {
                ACGActionButton(
                    title: ble.isFindingDevice ? "停止震动" : "呼叫设备",
                    icon: ble.isFindingDevice ? "waveform.slash" : "bell.badge.fill",
                    color: ble.isFindingDevice ? ACGTheme.peach : ACGTheme.sky,
                    isFilled: ble.isFindingDevice
                ) {
                    Task { await ble.toggleFindDevice() }
                }

                if ble.deviceModel.supports(.deviceLock) {
                    ACGActionButton(
                        title: ble.isDeviceLocked ? "解除锁定" : "锁定设备",
                        icon: ble.isDeviceLocked ? "lock.open.fill" : "lock.fill",
                        color: ble.isDeviceLocked ? ACGTheme.mint : ACGTheme.coral,
                        isFilled: ble.isDeviceLocked
                    ) {
                        Task { await ble.setDeviceLocked(!ble.isDeviceLocked) }
                    }
                }
            }
        }
    }

    private var vibrationSummary: String {
        let v = ble.vibrationSettings
        let count = [v.heatingStart, v.startingToUse, v.puffEnd, v.manuallyTerminated, v.chargeStart == true]
            .filter { $0 }.count
        return "已开 \(count) 项"
    }
}

private struct ACGToggleRow: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(color, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                Text(subtitle)
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(color)
        }
    }
}

private struct VibrationSettingsView: View {
    @Environment(BLEManager.self) private var ble

    var body: some View {
        ZStack {
            ACGCanvasBackground()

            ScrollView {
                VStack(spacing: 16) {
                    ACGSectionHeader(title: "主杆震动提醒", icon: "waveform", color: ACGTheme.lavender)
                    ACGCard(accent: ACGTheme.lavender, padding: 14) {
                        VStack(spacing: 12) {
                            ACGToggleRow(
                                title: "开始加热",
                                subtitle: "启动预热时轻震提示",
                                icon: "flame.fill",
                                color: ACGTheme.peach,
                                isOn: binding(\.heatingStart)
                            )
                            Divider()
                            ACGToggleRow(
                                title: "预热完成",
                                subtitle: "可以开始抽吸时震动",
                                icon: "checkmark.circle.fill",
                                color: ACGTheme.mint,
                                isOn: binding(\.startingToUse)
                            )
                            Divider()
                            ACGToggleRow(
                                title: "即将结束",
                                subtitle: "最后两口前提醒",
                                icon: "hourglass.bottomhalf.filled",
                                color: ACGTheme.sakura,
                                isOn: binding(\.puffEnd)
                            )
                            Divider()
                            ACGToggleRow(
                                title: "手动中止",
                                subtitle: "长按提前结束加热时震动",
                                icon: "stop.circle.fill",
                                color: ACGTheme.coral,
                                isOn: binding(\.manuallyTerminated)
                            )
                        }
                    }

                    if ble.deviceModel.supports(.chargeStartVibration) {
                        ACGSectionHeader(title: "充电盒提醒", icon: "battery.100.bolt", color: ACGTheme.sky)
                        ACGCard(accent: ACGTheme.sky, padding: 14) {
                            ACGToggleRow(
                                title: "放回开始充电",
                                subtitle: "主杆放入充电盒开始充电时震动",
                                icon: "bolt.fill",
                                color: ACGTheme.sky,
                                isOn: Binding(
                                    get: { ble.vibrationSettings.chargeStart ?? false },
                                    set: { newValue in
                                        var updated = ble.vibrationSettings
                                        updated.chargeStart = newValue
                                        Task { await ble.setVibration(updated) }
                                    }
                                )
                            )
                        }
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle("震动设置")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func binding(_ keyPath: WritableKeyPath<VibrationSettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { ble.vibrationSettings[keyPath: keyPath] },
            set: { newValue in
                var updated = ble.vibrationSettings
                updated[keyPath: keyPath] = newValue
                Task { await ble.setVibration(updated) }
            }
        )
    }
}
