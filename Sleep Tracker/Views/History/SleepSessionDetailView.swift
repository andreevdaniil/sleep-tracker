import SwiftUI

struct SleepSessionDetailView: View {
    @EnvironmentObject private var store: SleepStore
    @Environment(\.dismiss) private var dismiss

    let sessionID: UUID

    @State private var showEditor = false
    @State private var showDeleteConfirmation = false

    var body: some View {
        Group {
            if let session = store.session(id: sessionID) {
                ScrollView {
                    VStack(spacing: 16) {
                        summaryCard(session: session)
                        metricsCard(session: session)
                        checklistCard(title: SleepItemCategory.habit.title, items: session.habits, tint: SleepTheme.primary)
                        checklistCard(title: SleepItemCategory.positive.title, items: session.positiveFactors, tint: SleepTheme.positive)
                        checklistCard(title: SleepItemCategory.negative.title, items: session.negativeFactors, tint: SleepTheme.negative)

                        if !session.notes.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Заметки")
                                    .font(.headline)
                                    .foregroundStyle(SleepTheme.textPrimary)
                                Text(session.notes)
                                    .foregroundStyle(SleepTheme.textPrimary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .sleepCard()
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
                .navigationTitle("Сеанс сна")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Изменить") {
                            showEditor = true
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .destructive) {
                            showDeleteConfirmation = true
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
                .sheet(isPresented: $showEditor) {
                    NavigationStack {
                        EditSleepSessionView(sessionID: sessionID)
                            .environmentObject(store)
                    }
                }
                .alert("Удалить запись?", isPresented: $showDeleteConfirmation) {
                    Button("Удалить", role: .destructive) {
                        store.deleteSession(id: sessionID)
                        dismiss()
                    }
                    Button("Отмена", role: .cancel) {}
                } message: {
                    Text("Эту запись нельзя будет восстановить.")
                }
            } else {
                VStack(spacing: 12) {
                    Text("Запись не найдена")
                        .font(.headline)
                        .foregroundStyle(SleepTheme.textPrimary)
                    Text("Похоже, она уже была удалена.")
                        .foregroundStyle(SleepTheme.textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sleepBackground()
    }

    private func summaryCard(session: SleepSession) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(SleepTheme.sessionDateFormatter.string(from: session.wakeTime))
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(SleepTheme.textSecondary)
                .lineLimit(1)

            Text(SleepTheme.durationText(from: session.duration))
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(SleepTheme.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text("\(SleepTheme.timeFormatter.string(from: session.bedtime)) - \(SleepTheme.timeFormatter.string(from: session.wakeTime))")
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundStyle(SleepTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sleepCard()
    }

    private func metricsCard(session: SleepSession) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                MetricPill(label: "Состояние утром", value: "\(session.morningState)/10", tint: SleepTheme.accent)
                MetricPill(label: "Легкость засыпания", value: "\(session.fallAsleepEase)/10", tint: SleepTheme.highlight)
            }

            MetricPill(label: "Пробуждения за ночь", value: "\(session.awakenings)", tint: SleepTheme.primary)
        }
        .sleepCard()
    }

    @ViewBuilder
    private func checklistCard(title: String, items: [SleepSelectionSnapshot], tint: Color) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(SleepTheme.textPrimary)
                    .lineLimit(1)

                ForEach(items) { item in
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(tint)
                        Text(item.title)
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundStyle(SleepTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(SleepTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
            .sleepCard()
        }
    }
}

struct EditSleepSessionView: View {
    @EnvironmentObject private var store: SleepStore
    @Environment(\.dismiss) private var dismiss

    let sessionID: UUID

    @State private var draft = SleepSessionDraft()
    @State private var showManageFactors = false

    var body: some View {
        Group {
            if store.session(id: sessionID) != nil {
                ScrollView {
                    SleepSessionForm(
                        draft: $draft,
                        store: store,
                        manageItemsAction: { showManageFactors = true },
                        saveTitle: "Сохранить изменения",
                        saveAction: saveChanges,
                        saveFootnote: nil
                    )
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                .navigationTitle("Редактирование")
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Отмена") {
                            dismiss()
                        }
                    }
                }
                .sheet(isPresented: $showManageFactors) {
                    NavigationStack {
                        ManageFactorsView()
                            .environmentObject(store)
                    }
                }
                .sleepBackground()
                .scrollIndicators(.hidden)
                .onAppear {
                    if let session = store.session(id: sessionID) {
                        draft = SleepSessionDraft(session: session)
                    }
                }
            } else {
                Text("Запись не найдена")
                    .foregroundStyle(SleepTheme.textSecondary)
            }
        }
    }

    private func saveChanges() {
        guard store.upsertSession(from: draft, editingID: sessionID) else {
            return
        }
        dismiss()
    }
}
