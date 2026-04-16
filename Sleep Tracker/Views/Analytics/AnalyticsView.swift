import Charts
import SwiftUI

struct AnalyticsView: View {
    @EnvironmentObject private var store: SleepStore
    @State private var filter = AnalyticsFilter()

    private var filteredSessions: [SleepSession] {
        filter.filteredSessions(from: store.sortedSessions)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    filterSection

                    if store.sortedSessions.isEmpty {
                        emptyState
                    } else if filteredSessions.isEmpty {
                        filteredEmptyState
                    } else {
                        ForEach(AnalyticsMetric.allCases) { metric in
                            NavigationLink(value: metric) {
                                MetricCard(metric: metric, sessions: filteredSessions)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.hidden)
            .navigationTitle("Аналитика")
            .navigationDestination(for: AnalyticsMetric.self) { metric in
                MetricDetailView(metric: metric, sessions: filteredSessions, filterLabel: filter.summaryLabel())
            }
            .sleepBackground()
        }
    }

    private var filterSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Период")
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(SleepTheme.textPrimary)
                    .lineLimit(1)

                Spacer()

                Text(filter.summaryLabel())
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(SleepTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(AnalyticsRangePreset.allCases) { preset in
                        FilterChip(title: preset.title, isSelected: filter.preset == preset) {
                            filter.preset = preset
                        }
                    }
                }
            }

            if filter.preset == .custom {
                HStack(spacing: 10) {
                    customDateCard(title: "С", selection: $filter.customStart)
                    customDateCard(title: "По", selection: $filter.customEnd)
                }
            }
        }
        .sleepCard()
    }

    private func customDateCard(title: String, selection: Binding<Date>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(SleepTheme.textSecondary)
                .lineLimit(1)
            DatePicker("", selection: selection, displayedComponents: .date)
                .labelsHidden()
                .datePickerStyle(.compact)
                .tint(SleepTheme.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(SleepTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(SleepTheme.border, lineWidth: 1)
        )
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Text("Сначала добавь несколько ночей")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(SleepTheme.textPrimary)
            Text("Когда появятся записи, здесь сразу будут средние значения и графики по каждой метрике.")
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(SleepTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 320)
    }

    private var filteredEmptyState: some View {
        VStack(spacing: 16) {
            Text("В этом периоде пока пусто")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(SleepTheme.textPrimary)
            Text("Смени фильтр или выбери другой диапазон, чтобы увидеть аналитику.")
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(SleepTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 260)
        .sleepCard()
    }
}

struct MetricCard: View {
    let metric: AnalyticsMetric
    let sessions: [SleepSession]

    var points: [MetricPoint] {
        metric.points(from: sessions)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Label(metric.shortTitle, systemImage: metric.icon)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(SleepTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)

                    Text(metric.averageLabel(for: sessions))
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(metric.tint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(SleepTheme.textSecondary)
                    .padding(.top, 6)
            }

            if !points.isEmpty {
                MiniMetricChart(metric: metric, points: Array(points.suffix(12)))
                    .frame(height: 70)
            }
        }
        .sleepCard()
    }
}

struct MiniMetricChart: View {
    let metric: AnalyticsMetric
    let points: [MetricPoint]

    var body: some View {
        Chart(points) { point in
            AreaMark(
                x: .value("Дата", point.date),
                y: .value(metric.title, point.value)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(metric.tint.opacity(0.18))

            LineMark(
                x: .value("Дата", point.date),
                y: .value(metric.title, point.value)
            )
            .interpolationMethod(.catmullRom)
            .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            .foregroundStyle(metric.tint)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartPlotStyle { plotArea in
            plotArea.background(Color.clear)
        }
        .chartYScale(domain: metric.chartDomain(for: points))
    }
}
