import SwiftUI

struct ScannerSheetView: View {
    @Environment(BLEManager.self) private var ble
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var ble = ble

        NavigationStack {
            ZStack {
                ACGCanvasBackground()

                ScrollView {
                    VStack(spacing: 14) {
                        ACGCard(padding: 14) {
                            Toggle(isOn: $ble.showAllBLEDevices) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("显示附近全部蓝牙设备")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                    Text("默认只筛 IQOS，搜不到时可开启排查")
                                        .font(.system(size: 11, design: .rounded))
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .tint(ACGTheme.sakura)
                            .onChange(of: ble.showAllBLEDevices) { _, _ in
                                if ble.connectionState == .scanning {
                                    ble.startScan()
                                }
                            }
                        }

                        ACGSectionHeader(title: "附近的伙伴", icon: "dot.radiowaves.left.and.right", color: ACGTheme.sky)

                        if ble.discoveredDevices.isEmpty {
                            ACGCard(accent: ACGTheme.sky) {
                                HStack(spacing: 12) {
                                    if ble.connectionState == .scanning {
                                        ProgressView()
                                            .tint(ACGTheme.sky)
                                        Text("雷达正在搜索附近 IQOS 信号…")
                                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                                            .foregroundStyle(.secondary)
                                    } else {
                                        Text("暂未发现设备，点右上角重新扫描")
                                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                }
                            }
                        } else {
                            ForEach(ble.discoveredDevices) { item in
                                Button {
                                    ble.connect(to: item)
                                    dismiss()
                                } label: {
                                    ACGCard(accent: ACGTheme.sky, padding: 14) {
                                        HStack(spacing: 12) {
                                            Image(systemName: "sparkles")
                                                .font(.system(size: 16, weight: .bold))
                                                .foregroundStyle(.white)
                                                .frame(width: 38, height: 38)
                                                .background(ACGTheme.sky, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(item.name)
                                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                                    .foregroundStyle(.primary)
                                                Text(item.model.rawValue)
                                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                                    .foregroundStyle(.secondary)
                                            }
                                            Spacer()
                                            ACGBadge(text: "\(item.rssi) dBm", color: ACGTheme.mint)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        ACGSectionHeader(title: "无真机体验", icon: "wand.and.stars", color: ACGTheme.lavender)

                        ACGActionButton(
                            title: "启动模拟设备 (ILUMA i PRIME)",
                            icon: "sparkles",
                            color: ACGTheme.lavender,
                            isFilled: true
                        ) {
                            ble.connectDemoDevice()
                            dismiss()
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("雷达扫描")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") {
                        ble.stopScan()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button(ble.connectionState == .scanning ? "停止" : "重扫") {
                        if ble.connectionState == .scanning {
                            ble.stopScan()
                        } else {
                            ble.startScan()
                        }
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                if !ble.connectionState.isActive {
                    ble.startScan()
                }
            }
            .onDisappear {
                ble.stopScan()
            }
        }
    }
}
