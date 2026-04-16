import Charts
import SwiftUI

enum AnalyticsRangePreset: String, CaseIterable, Identifiable {
    case week
    case month
    case all
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .week:
            return "7 дней"
        case .month:
            return "30 дней"
        case .all:
            return "Все"
        case .custom:
            return "Свой"
        }
    }
}

struct AnalyticsFilter {
    var preset: AnalyticsRangePreset = .month
    var customStart: Date = Calendar.current.date(byAdding: .day, value: -13, to: .now) ?? .now
    var customEnd: Date = .now

    func filteredSessions(from sessions: [SleepSession], calendar: Calendar = .current) -> [SleepSession] {
        guard let interval = dateInterval(calendar: calendar) else {
            return sessions
        }

        return sessions.filter { interval.contains($0.wakeTime) }
    }

    func summaryLabel(calendar: Calendar = .current) -> String {
        switch preset {
        case .week:
            return "Последние 7 дней"
        case .month:
            return "Последние 30 дней"
        case .all:
            return "За все время"
        case .custom:
            let start = min(customStart, customEnd)
            let end = max(customStart, customEnd)
            return "\(SleepTheme.shortDateFormatter.string(from: start)) - \(SleepTheme.shortDateFormatter.string(from: end))"
        }
    }

    private func dateInterval(calendar: Calendar) -> DateInterval? {
        let now = Date()

        switch preset {
        case .all:
            return nil
        case .week:
            guard let start = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: now)),
                  let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) else {
                return nil
            }
            return DateInterval(start: start, end: end)
        case .month:
            guard let start = calendar.date(byAdding: .day, value: -29, to: calendar.startOfDay(for: now)),
                  let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) else {
                return nil
            }
            return DateInterval(start: start, end: end)
        case .custom:
            let startDay = calendar.startOfDay(for: min(customStart, customEnd))
            let endDay = calendar.startOfDay(for: max(customStart, customEnd))
            let end = calendar.date(byAdding: .day, value: 1, to: endDay) ?? endDay
            return DateInterval(start: startDay, end: end)
        }
    }
}

enum AnalyticsMetric: String, CaseIterable, Identifiable, Hashable {
    case duration
    case awakenings
    case bedtime
    case wakeTime
    case morningState
    case fallAsleepEase

    var id: String { rawValue }

    var title: String {
        switch self {
        case .duration:
            return "Средняя длительность сна"
        case .awakenings:
            return "Среднее число пробуждений"
        case .bedtime:
            return "Среднее время засыпания"
        case .wakeTime:
            return "Среднее время пробуждения"
        case .morningState:
            return "Среднее состояние утром"
        case .fallAsleepEase:
            return "Средняя легкость засыпания"
        }
    }

    var shortTitle: String {
        switch self {
        case .duration:
            return "Длительность"
        case .awakenings:
            return "Пробуждения"
        case .bedtime:
            return "Время засыпания"
        case .wakeTime:
            return "Время пробуждения"
        case .morningState:
            return "Состояние утром"
        case .fallAsleepEase:
            return "Легкость засыпания"
        }
    }

    var icon: String {
        switch self {
        case .duration:
            return "moon.stars.fill"
        case .awakenings:
            return "bell.badge.fill"
        case .bedtime:
            return "bed.double.fill"
        case .wakeTime:
            return "sun.max.fill"
        case .morningState:
            return "face.smiling.fill"
        case .fallAsleepEase:
            return "sparkles"
        }
    }

    var tint: Color {
        switch self {
        case .duration:
            return SleepTheme.primary
        case .awakenings:
            return SleepTheme.accent
        case .bedtime:
            return SleepTheme.highlight
        case .wakeTime:
            return SleepTheme.positive
        case .morningState:
            return SleepTheme.accent
        case .fallAsleepEase:
            return SleepTheme.highlight
        }
    }

    func averageLabel(for sessions: [SleepSession]) -> String {
        switch self {
        case .duration:
            guard let value = SleepInsights.averageDurationHours(from: sessions) else { return "Нет данных" }
            return SleepTheme.durationText(from: value * 3600)
        case .awakenings:
            guard let value = SleepInsights.averageAwakenings(from: sessions) else { return "Нет данных" }
            return SleepTheme.compactNumber(value)
        case .bedtime:
            guard let value = SleepInsights.averageBedtime(from: sessions) else { return "Нет данных" }
            return SleepInsights.timeString(from: value)
        case .wakeTime:
            guard let value = SleepInsights.averageWakeTime(from: sessions) else { return "Нет данных" }
            return SleepInsights.timeString(from: value)
        case .morningState:
            guard let value = SleepInsights.averageMorningState(from: sessions) else { return "Нет данных" }
            return "\(SleepTheme.compactNumber(value))/10"
        case .fallAsleepEase:
            guard let value = SleepInsights.averageFallAsleepEase(from: sessions) else { return "Нет данных" }
            return "\(SleepTheme.compactNumber(value))/10"
        }
    }

    func points(from sessions: [SleepSession]) -> [MetricPoint] {
        sessions
            .sorted { $0.wakeTime < $1.wakeTime }
            .map { session in
                MetricPoint(
                    date: session.wakeTime,
                    value: value(for: session)
                )
            }
    }

    func value(for session: SleepSession) -> Double {
        switch self {
        case .duration:
            return session.durationHours
        case .awakenings:
            return Double(session.awakenings)
        case .bedtime:
            return SleepInsights.hourValue(for: session.bedtime)
        case .wakeTime:
            return SleepInsights.hourValue(for: session.wakeTime)
        case .morningState:
            return Double(session.morningState)
        case .fallAsleepEase:
            return Double(session.fallAsleepEase)
        }
    }

    func axisLabel(for value: Double) -> String {
        switch self {
        case .duration:
            return SleepTheme.compactNumber(value) + " ч"
        case .awakenings:
            return SleepTheme.compactNumber(value)
        case .bedtime, .wakeTime:
            return SleepInsights.timeString(from: value)
        case .morningState, .fallAsleepEase:
            return SleepTheme.compactNumber(value)
        }
    }

    func chartDomain(for points: [MetricPoint]) -> ClosedRange<Double> {
        switch self {
        case .bedtime, .wakeTime:
            return 0...24
        case .morningState, .fallAsleepEase:
            return 0...10
        case .awakenings:
            let maxValue = max(points.map(\.value).max() ?? 0, 3)
            return 0...(ceil(maxValue) + 1)
        case .duration:
            let maxValue = max(points.map(\.value).max() ?? 0, 8)
            return 0...(ceil(maxValue) + 1)
        }
    }
}

struct MetricPoint: Identifiable {
    let id = UUID()
    let date: Date
    let value: Double
}

struct MetricDetailView: View {
    let metric: AnalyticsMetric
    let sessions: [SleepSession]
    let filterLabel: String

    var points: [MetricPoint] {
        metric.points(from: sessions)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(metric.title)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(SleepTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    Text(metric.averageLabel(for: sessions))
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(metric.tint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    HStack(spacing: 10) {
                        Text(filterLabel)
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(SleepTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        Spacer()

                        Text("Записей: \(sessions.count)")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(SleepTheme.textSecondary)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .sleepCard()

                if !points.isEmpty {
                    Chart(points) { point in
                        AreaMark(
                            x: .value("Дата", point.date),
                            y: .value(metric.shortTitle, point.value)
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(metric.tint.opacity(0.16))

                        LineMark(
                            x: .value("Дата", point.date),
                            y: .value(metric.shortTitle, point.value)
                        )
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                        .foregroundStyle(metric.tint)

                        PointMark(
                            x: .value("Дата", point.date),
                            y: .value(metric.shortTitle, point.value)
                        )
                        .foregroundStyle(metric.tint)
                    }
                    .chartYScale(domain: metric.chartDomain(for: points))
                    .chartYAxis {
                        AxisMarks(position: .leading) { value in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6))
                                .foregroundStyle(SleepTheme.border)
                            if let doubleValue = value.as(Double.self) {
                                AxisValueLabel(metric.axisLabel(for: doubleValue))
                            }
                        }
                    }
                    .chartXAxis {
                        AxisMarks(values: .automatic(desiredCount: min(max(points.count, 2), 6))) { value in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6))
                                .foregroundStyle(SleepTheme.border)
                            AxisTick()
                            AxisValueLabel {
                                if let date = value.as(Date.self) {
                                    Text(SleepTheme.shortDateFormatter.string(from: date))
                                }
                            }
                        }
                    }
                    .frame(height: 280)
                    .sleepCard()
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .navigationTitle(metric.shortTitle)
        .navigationBarTitleDisplayMode(.inline)
        .sleepBackground()
    }
}
