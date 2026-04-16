import SwiftUI

enum SleepTheme {
    static let backgroundTop = Color(red: 0.08, green: 0.10, blue: 0.12)
    static let backgroundBottom = Color(red: 0.13, green: 0.09, blue: 0.08)
    static let surface = Color(red: 0.12, green: 0.14, blue: 0.17)
    static let surfaceMuted = Color(red: 0.15, green: 0.17, blue: 0.20)
    static let surfaceRaised = Color(red: 0.18, green: 0.20, blue: 0.24)
    static let border = Color.white.opacity(0.08)
    static let primary = Color(red: 0.33, green: 0.80, blue: 0.74)
    static let accent = Color(red: 0.98, green: 0.50, blue: 0.41)
    static let highlight = Color(red: 0.93, green: 0.76, blue: 0.26)
    static let positive = Color(red: 0.47, green: 0.82, blue: 0.52)
    static let negative = Color(red: 0.95, green: 0.45, blue: 0.42)
    static let textPrimary = Color(red: 0.97, green: 0.97, blue: 0.98)
    static let textSecondary = Color(red: 0.67, green: 0.70, blue: 0.75)

    static func durationText(from interval: TimeInterval) -> String {
        let totalMinutes = max(Int(interval.rounded() / 60), 0)
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        switch (hours, minutes) {
        case let (h, 0):
            return "\(h) ч"
        case let (0, m):
            return "\(m) мин"
        default:
            return "\(hours) ч \(minutes) мин"
        }
    }

    static func compactNumber(_ value: Double) -> String {
        String(format: value == floor(value) ? "%.0f" : "%.1f", value)
    }

    static let sessionDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMMM, EEEE"
        return formatter
    }()

    static let shortDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMM"
        return formatter
    }()

    static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}

struct SleepBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                LinearGradient(
                    colors: [SleepTheme.backgroundTop, SleepTheme.backgroundBottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
    }
}

extension View {
    func sleepBackground() -> some View {
        modifier(SleepBackground())
    }

    func sleepCard() -> some View {
        padding(18)
            .background(SleepTheme.surface, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(SleepTheme.border, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.18), radius: 18, x: 0, y: 10)
    }
}

struct ScoreSelector: View {
    let title: String
    let tint: Color
    @Binding var value: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(SleepTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
                Text("\(value)/10")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(tint)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(0...10, id: \.self) { score in
                        Button {
                            value = score
                        } label: {
                            Text("\(score)")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(value == score ? Color.white : SleepTheme.textPrimary)
                                .frame(width: 40, height: 40)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(value == score ? tint : SleepTheme.surfaceRaised)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(value == score ? tint.opacity(0.2) : SleepTheme.border, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

struct ChecklistToggleRow: View {
    let title: String
    let isOn: Bool
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isOn ? tint : SleepTheme.textSecondary)

                Text(title)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(SleepTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isOn ? tint.opacity(0.14) : SleepTheme.surfaceMuted)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isOn ? tint.opacity(0.28) : SleepTheme.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct MetricPill: View {
    let label: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(SleepTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
        .padding(12)
        .background(SleepTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(SleepTheme.border, lineWidth: 1)
        )
    }
}

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(isSelected ? Color.white : SleepTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(isSelected ? SleepTheme.primary.opacity(0.9) : SleepTheme.surfaceRaised)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(isSelected ? SleepTheme.primary.opacity(0.22) : SleepTheme.border, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}
