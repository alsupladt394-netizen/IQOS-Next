import SwiftUI

/// Flat 2D anime/pastel-pop vector illustration of an IQOS ILUMA device
/// that reacts to connection, battery, lock, and find-device states.
struct AnimeMascotView: View {
    enum Mood {
        case happy
        case lowBattery
        case sleeping
        case finding
        case locked

        var speechText: String {
            switch self {
            case .happy: return "设备已就绪 · 状态良好 ✨"
            case .lowBattery: return "电量偏低，记得充电 ⚡"
            case .sleeping: return "等待蓝牙连接中… Zzz"
            case .finding: return "正在震动呼叫设备 🎵"
            case .locked: return "设备已锁定 🔒"
            }
        }

        var accentColor: Color {
            switch self {
            case .happy: return ACGTheme.sakura
            case .lowBattery: return ACGTheme.peach
            case .sleeping: return ACGTheme.lavender
            case .finding: return ACGTheme.sky
            case .locked: return ACGTheme.coral
            }
        }
    }

    let mood: Mood
    @State private var floatOffset: CGFloat = 0
    @State private var pulseScale: CGFloat = 1.0

    private let ink = Color(red: 0.16, green: 0.18, blue: 0.28)

    var body: some View {
        ZStack {
            // Soft circular pastel aura
            Circle()
                .fill(mood.accentColor.opacity(0.15))
                .frame(width: 82, height: 82)
                .scaleEffect(mood == .finding ? pulseScale : 1.0)
                .overlay(
                    Circle()
                        .strokeBorder(mood.accentColor.opacity(0.35), lineWidth: 1.5)
                )

            // Flat 2D IQOS ILUMA Pocket Charger + Holder Stick
            HStack(alignment: .bottom, spacing: 5) {
                // Pocket Charger body
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Color.white)
                        .frame(width: 34, height: 54)
                        .overlay(
                            // Colored side door wrap (signature ILUMA look)
                            HStack(spacing: 0) {
                                Spacer(minLength: 10)
                                UnevenRoundedRectangle(
                                    topLeadingRadius: 4,
                                    bottomLeadingRadius: 4,
                                    bottomTrailingRadius: 10,
                                    topTrailingRadius: 10
                                )
                                .fill(mood.accentColor)
                            }
                            .padding(2)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(ink, lineWidth: 2)
                        )

                    // 4 tiny status LED dots on the left spine
                    VStack(spacing: 3) {
                        ForEach(0..<4, id: \.self) { idx in
                            Circle()
                                .fill(ledColor(index: idx))
                                .frame(width: 3.5, height: 3.5)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 6)
                    .padding(.top, 11)
                }

                // Holder Stick
                VStack(spacing: 0) {
                    // Top metallic ring cap
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(ACGTheme.sky)
                        .frame(width: 11, height: 9)
                        .overlay(
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .strokeBorder(ink, lineWidth: 1.8)
                        )

                    // Stick barrel
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(Color.white)
                        .frame(width: 13, height: 42)
                        .overlay(
                            VStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(mood.accentColor.opacity(0.85))
                                    .frame(width: 5, height: 11)
                                Spacer()
                            }
                            .padding(.top, 7)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .strokeBorder(ink, lineWidth: 2)
                        )
                        .offset(y: -2)
                }
            }
            .offset(y: floatOffset)

            // Floating status badge
            badgeIcon
                .offset(x: 30, y: -28)
        }
        .frame(width: 86, height: 86)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                floatOffset = -3.0
            }
            withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) {
                pulseScale = 1.08
            }
        }
    }

    private func ledColor(index: Int) -> Color {
        switch mood {
        case .sleeping:
            return Color.gray.opacity(0.35)
        case .lowBattery:
            return index == 3 ? ACGTheme.coral : Color.gray.opacity(0.25)
        case .locked:
            return ACGTheme.coral.opacity(0.8)
        case .happy, .finding:
            return ACGTheme.sky
        }
    }

    @ViewBuilder
    private var badgeIcon: some View {
        let symbol: String = {
            switch mood {
            case .happy: return "sparkle"
            case .lowBattery: return "bolt.fill"
            case .sleeping: return "moon.zzz.fill"
            case .finding: return "waveform"
            case .locked: return "lock.fill"
            }
        }()

        Image(systemName: symbol)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 22, height: 22)
            .background(mood.accentColor, in: Circle())
            .overlay(Circle().strokeBorder(.white, lineWidth: 1.5))
    }
}
