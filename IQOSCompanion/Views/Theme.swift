import SwiftUI

/// Flat ACG / Anime-inspired adaptive color palette & typography tokens.
enum ACGTheme {
    // Primary pastel-pop accents
    static let sakura = Color(red: 1.00, green: 0.42, blue: 0.62)      // #FF6B9D
    static let sky = Color(red: 0.28, green: 0.76, blue: 0.96)         // #47C2F5
    static let mint = Color(red: 0.22, green: 0.83, blue: 0.65)        // #38D4A6
    static let lavender = Color(red: 0.59, green: 0.46, blue: 0.98)    // #9775FA
    static let peach = Color(red: 1.00, green: 0.66, blue: 0.30)       // #FFA84D
    static let coral = Color(red: 1.00, green: 0.44, blue: 0.44)       // #FF7070

    static func canvasBackground(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.08, green: 0.09, blue: 0.14)  // #141724
            : Color(red: 0.96, green: 0.97, blue: 0.99)  // #F5F7FC
    }

    static func cardBackground(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.12, green: 0.14, blue: 0.21)  // #1F2436
            : Color.white
    }

    static func cardBorder(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.22, green: 0.25, blue: 0.38)
            : Color(red: 0.87, green: 0.89, blue: 0.95)
    }

    static func flatShadow(_ scheme: ColorScheme, accent: Color? = nil) -> Color {
        if let accent {
            return accent.opacity(scheme == .dark ? 0.28 : 0.22)
        }
        return scheme == .dark
            ? Color.black.opacity(0.45)
            : Color(red: 0.78, green: 0.82, blue: 0.92).opacity(0.45)
    }

    static func subtleSurface(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.16, green: 0.18, blue: 0.28)
            : Color(red: 0.94, green: 0.95, blue: 0.98)
    }
}

/// Flat 2D ACG Card with crisp border and offset drop shadow.
struct ACGCard<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    var accent: Color? = nil
    var padding: CGFloat = 16
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(ACGTheme.cardBackground(scheme))
                    .shadow(color: ACGTheme.flatShadow(scheme, accent: accent), radius: 0, x: 0, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(
                        accent?.opacity(scheme == .dark ? 0.45 : 0.35) ?? ACGTheme.cardBorder(scheme),
                        lineWidth: 1.5
                    )
            )
    }
}

/// Cute flat pill badge.
struct ACGBadge: View {
    let text: String
    var icon: String? = nil
    var color: Color = ACGTheme.sakura

    var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
            }
            Text(text)
                .font(.system(size: 11, weight: .bold, design: .rounded))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color.opacity(0.14), in: Capsule())
        .overlay(
            Capsule().strokeBorder(color.opacity(0.32), lineWidth: 1)
        )
    }
}

/// Tactile flat 2D anime-style button with crisp bottom lip.
struct ACGActionButton: View {
    let title: String
    let icon: String
    var color: Color = ACGTheme.sakura
    var isFilled: Bool = true
    var action: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
            }
            .foregroundStyle(isFilled ? .white : color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isFilled ? color : color.opacity(scheme == .dark ? 0.16 : 0.11))
                    .shadow(color: color.opacity(isFilled ? 0.38 : 0.16), radius: 0, x: 0, y: 3)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(color.opacity(isFilled ? 0.0 : 0.4), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }
}

/// Decorative soft pastel backdrop with subtle anime sparkle dots.
struct ACGCanvasBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            ACGTheme.canvasBackground(scheme)
                .ignoresSafeArea()

            GeometryReader { geo in
                Circle()
                    .fill(ACGTheme.sakura.opacity(scheme == .dark ? 0.09 : 0.12))
                    .frame(width: 240, height: 240)
                    .offset(x: geo.size.width - 130, y: -70)

                Circle()
                    .fill(ACGTheme.sky.opacity(scheme == .dark ? 0.08 : 0.11))
                    .frame(width: 200, height: 200)
                    .offset(x: -70, y: geo.size.height * 0.42)

                Circle()
                    .fill(ACGTheme.lavender.opacity(scheme == .dark ? 0.07 : 0.08))
                    .frame(width: 170, height: 170)
                    .offset(x: geo.size.width - 100, y: geo.size.height * 0.78)
            }
            .ignoresSafeArea()
        }
    }
}

/// Section header in rounded anime style.
struct ACGSectionHeader: View {
    let title: String
    var icon: String? = nil
    var color: Color = ACGTheme.sakura

    var body: some View {
        HStack(spacing: 6) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(color)
            }
            Text(title)
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundStyle(.primary)
            Spacer()
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }
}
