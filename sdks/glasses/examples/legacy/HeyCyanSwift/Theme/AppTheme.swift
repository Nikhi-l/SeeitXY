//
//  AppTheme.swift
//  HeyCyanSwift
//
//  Modern design system inspired by premium glass design
//

import SwiftUI

// MARK: - App Theme
struct AppTheme {
    // Primary Colors
    static let purple50 = Color(red: 0.97, green: 0.96, blue: 1.0)
    static let purple100 = Color(red: 0.95, green: 0.91, blue: 0.99)
    static let purple400 = Color(red: 0.65, green: 0.45, blue: 0.95)
    static let purple500 = Color(red: 0.55, green: 0.35, blue: 0.90)
    static let purple600 = Color(red: 0.45, green: 0.25, blue: 0.80)

    static let pink50 = Color(red: 1.0, green: 0.96, blue: 0.98)
    static let pink200 = Color(red: 0.98, green: 0.85, blue: 0.92)

    static let blue50 = Color(red: 0.94, green: 0.97, blue: 1.0)
    static let blue200 = Color(red: 0.78, green: 0.88, blue: 1.0)
    static let blue400 = Color(red: 0.38, green: 0.60, blue: 0.95)
    static let blue500 = Color(red: 0.30, green: 0.52, blue: 0.90)
    static let blue600 = Color(red: 0.25, green: 0.45, blue: 0.85)

    // Semantic Colors
    static let emerald400 = Color(red: 0.20, green: 0.83, blue: 0.60)
    static let emerald500 = Color(red: 0.16, green: 0.76, blue: 0.54)
    static let emerald600 = Color(red: 0.05, green: 0.63, blue: 0.45)

    static let red50 = Color(red: 1.0, green: 0.95, blue: 0.95)
    static let red100 = Color(red: 1.0, green: 0.89, blue: 0.89)
    static let red500 = Color(red: 0.94, green: 0.27, blue: 0.27)
    static let red600 = Color(red: 0.86, green: 0.15, blue: 0.15)

    // Neutral Colors
    static let gray50 = Color(red: 0.98, green: 0.98, blue: 0.98)
    static let gray100 = Color(red: 0.96, green: 0.96, blue: 0.96)
    static let gray200 = Color(red: 0.90, green: 0.90, blue: 0.91)
    static let gray400 = Color(red: 0.62, green: 0.62, blue: 0.65)
    static let gray500 = Color(red: 0.45, green: 0.45, blue: 0.50)
    static let gray600 = Color(red: 0.35, green: 0.35, blue: 0.40)
    static let gray700 = Color(red: 0.25, green: 0.25, blue: 0.30)
    static let gray900 = Color(red: 0.10, green: 0.10, blue: 0.12)

    // Background Gradients
    static var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [purple50, pink50, blue50],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var softGradient: LinearGradient {
        LinearGradient(
            colors: [
                blue200.opacity(0.4),
                purple100.opacity(0.4),
                pink200.opacity(0.4)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // Card Styles
    struct CardStyle: ViewModifier {
        var padding: CGFloat = 20

        func body(content: Content) -> some View {
            content
                .padding(padding)
                .background(Color.white)
                .cornerRadius(24)
                .shadow(color: gray900.opacity(0.06), radius: 12, y: 4)
        }
    }

    struct StatCardStyle: ViewModifier {
        func body(content: Content) -> some View {
            content
                .padding(20)
                .background(Color.white)
                .cornerRadius(24)
                .shadow(color: gray900.opacity(0.04), radius: 8, y: 2)
        }
    }

    // Button Styles
    struct PrimaryButtonStyle: ButtonStyle {
        var isEnabled: Bool = true

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(isEnabled ? gray900 : gray400)
                .foregroundColor(.white)
                .cornerRadius(100)
                .shadow(color: gray900.opacity(0.2), radius: 16, y: 8)
                .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
                .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
        }
    }

    struct SecondaryButtonStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.white)
                .foregroundColor(gray900)
                .cornerRadius(100)
                .shadow(color: gray900.opacity(0.06), radius: 8, y: 2)
                .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
                .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
        }
    }

    struct ActionButtonStyle: ButtonStyle {
        var color: Color = gray50

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .padding(12)
                .background(color)
                .cornerRadius(16)
                .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
        }
    }
}

// MARK: - View Extensions
extension View {
    func cardStyle(padding: CGFloat = 20) -> some View {
        modifier(AppTheme.CardStyle(padding: padding))
    }

    func statCardStyle() -> some View {
        modifier(AppTheme.StatCardStyle())
    }
}

// MARK: - Status Badge
struct StatusBadge: View {
    let text: String
    var isLive: Bool = false

    var body: some View {
        HStack(spacing: 8) {
            if isLive {
                Circle()
                    .fill(AppTheme.emerald500)
                    .frame(width: 8, height: 8)
            }
            Text(text)
                .font(.subheadline)
                .foregroundColor(AppTheme.gray700)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.8))
        .background(.ultraThinMaterial)
        .cornerRadius(100)
        .shadow(color: AppTheme.gray900.opacity(0.04), radius: 4, y: 2)
    }
}

// MARK: - Stat Card
struct StatCard: View {
    let icon: String
    let iconColor: Color
    let title: String
    let value: String
    var trend: String? = nil
    var trendPositive: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppTheme.gray50)
                        .frame(width: 40, height: 40)

                    Image(systemName: icon)
                        .font(.system(size: 18))
                        .foregroundColor(AppTheme.gray700)
                }

                Spacer()

                if let trend = trend {
                    Text(trend)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(trendPositive ? AppTheme.emerald600 : AppTheme.red600)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.gray600)

                Text(value)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.gray900)
            }
        }
        .statCardStyle()
    }
}

// MARK: - Quick Action Card
struct QuickActionCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let backgroundColor: Color
    let iconColor: Color
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(backgroundColor)
                        .frame(width: 48, height: 48)

                    Image(systemName: icon)
                        .font(.system(size: 22))
                        .foregroundColor(iconColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(AppTheme.gray900)

                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(AppTheme.gray500)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
        }
        .buttonStyle(PlainButtonStyle())
        .scaleEffect(isPressed ? 0.98 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isPressed)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}

// MARK: - Management Row
struct ManagementRow: View {
    let icon: String
    let title: String
    let subtitle: String
    var badge: String? = nil
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(AppTheme.gray50)
                        .frame(width: 48, height: 48)

                    Image(systemName: icon)
                        .font(.system(size: 22))
                        .foregroundColor(AppTheme.gray700)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(AppTheme.gray900)

                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(AppTheme.gray500)
                }

                Spacer()

                if let badge = badge {
                    Text(badge)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppTheme.emerald500)
                        .cornerRadius(100)
                }
            }
            .cardStyle()
        }
        .buttonStyle(PlainButtonStyle())
        .scaleEffect(isPressed ? 0.99 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isPressed)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}

// MARK: - Section Header
struct SectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.subheadline)
            .foregroundColor(AppTheme.gray600)
            .padding(.leading, 4)
    }
}
