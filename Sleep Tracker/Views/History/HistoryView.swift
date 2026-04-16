import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var store: SleepStore

    var body: some View {
        NavigationStack {
            Group {
                if store.sortedSessions.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 14) {
                            ForEach(store.sortedSessions) { session in
                                NavigationLink {
                                    SleepSessionDetailView(sessionID: session.id)
                                } label: {
                                    SleepSessionRow(session: session)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button(role: .destructive) {
                                        store.deleteSession(id: session.id)
                                    } label: {
                                        Label("Удалить", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                    .scrollIndicators(.hidden)
                }
            }
            .navigationTitle("История")
            .sleepBackground()
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Text("История пока пустая")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(SleepTheme.textPrimary)
                .lineLimit(1)
            Text("Первая запись появится здесь сразу после сохранения сна.")
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(SleepTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
    }
}

struct SleepSessionRow: View {
    let session: SleepSession

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(SleepTheme.sessionDateFormatter.string(from: session.wakeTime))
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(SleepTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("\(SleepTheme.timeFormatter.string(from: session.bedtime)) - \(SleepTheme.timeFormatter.string(from: session.wakeTime))")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(SleepTheme.textSecondary)
                        .lineLimit(1)
                }
                Spacer()
                HStack(spacing: 12) {
                    Text(SleepTheme.durationText(from: session.duration))
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(SleepTheme.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(SleepTheme.textSecondary.opacity(0.8))
                }
            }

            HStack(spacing: 10) {
                MetricPill(label: "Утро", value: "\(session.morningState)/10", tint: SleepTheme.accent)
                MetricPill(label: "Засыпание", value: "\(session.fallAsleepEase)/10", tint: SleepTheme.highlight)
            }

            HStack(spacing: 10) {
                MetricPill(label: "Пробуждения", value: "\(session.awakenings)", tint: SleepTheme.primary)
            }
        }
        .sleepCard()
    }
}
