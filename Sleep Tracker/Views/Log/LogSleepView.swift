import SwiftUI

struct LogSleepView: View {
    @EnvironmentObject private var store: SleepStore

    @State private var draft = SleepSessionDraft()
    @State private var showManageFactors = false
    @State private var didSave = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    hero
                    SleepSessionForm(
                        draft: $draft,
                        store: store,
                        manageItemsAction: { showManageFactors = true },
                        saveTitle: "Сохранить сон",
                        saveAction: saveSession,
                        saveFootnote: didSave ? "Запись добавлена в историю." : nil
                    )
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .scrollIndicators(.hidden)
            .navigationTitle("Сон")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Пункты") {
                        showManageFactors = true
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
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Последняя ночь")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(SleepTheme.textSecondary)
                .lineLimit(1)

            HStack(alignment: .lastTextBaseline, spacing: 12) {
                Text(SleepTheme.durationText(from: draft.duration))
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundStyle(SleepTheme.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(SleepTheme.timeFormatter.string(from: draft.bedtime)) - \(SleepTheme.timeFormatter.string(from: draft.wakeTime))")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(SleepTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(SleepTheme.sessionDateFormatter.string(from: draft.wakeTime))
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(SleepTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }

            HStack(spacing: 10) {
                MetricPill(label: "Утро", value: "\(draft.morningState)/10", tint: SleepTheme.accent)
                MetricPill(label: "Засыпание", value: "\(draft.fallAsleepEase)/10", tint: SleepTheme.highlight)
            }
        }
        .sleepCard()
    }

    private func saveSession() {
        guard store.upsertSession(from: draft) else {
            return
        }

        withAnimation(.easeInOut(duration: 0.2)) {
            didSave = true
            draft = SleepSessionDraft(referenceDate: .now)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            didSave = false
        }
    }
}

struct SleepSessionForm: View {
    @Binding var draft: SleepSessionDraft
    @ObservedObject var store: SleepStore
    let manageItemsAction: () -> Void
    let saveTitle: String
    let saveAction: () -> Void
    let saveFootnote: String?

    var body: some View {
        VStack(spacing: 16) {
            timeSection
            stateSection
            awakeningsSection
            checklistSection
            notesSection
            saveSection
        }
    }

    private var timeSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Время")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(SleepTheme.textPrimary)

            dateRow(title: "Заснул", selection: $draft.bedtime)
            dateRow(title: "Проснулся", selection: $draft.wakeTime)

            if !draft.isValid {
                Label("Проверь время сна", systemImage: "exclamationmark.circle.fill")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(SleepTheme.negative)
                    .lineLimit(1)
            }
        }
        .sleepCard()
    }

    private func dateRow(title: String, selection: Binding<Date>) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(SleepTheme.textPrimary)
                .lineLimit(1)
            Spacer()
            DatePicker("", selection: selection, displayedComponents: [.date, .hourAndMinute])
                .labelsHidden()
                .tint(SleepTheme.primary)
                .colorScheme(.dark)
        }
        .padding(14)
        .background(SleepTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(SleepTheme.border, lineWidth: 1)
        )
    }

    private var stateSection: some View {
        VStack(spacing: 16) {
            ScoreSelector(title: "Состояние утром", tint: SleepTheme.accent, value: $draft.morningState)
            Divider()
            ScoreSelector(title: "Насколько легко было заснуть", tint: SleepTheme.highlight, value: $draft.fallAsleepEase)
        }
        .sleepCard()
    }

    private var awakeningsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Пробуждения")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(SleepTheme.textPrimary)

            Stepper(value: $draft.awakenings, in: 0...12) {
                HStack {
                    Text("Количество за ночь")
                        .foregroundStyle(SleepTheme.textPrimary)
                    Spacer()
                    Text("\(draft.awakenings)")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(SleepTheme.primary)
                }
            }
            .tint(SleepTheme.primary)
        }
        .sleepCard()
    }

    private var checklistSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Повторяющиеся пункты")
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(SleepTheme.textPrimary)
                    .lineLimit(1)
                Spacer()
                Button("Настроить", action: manageItemsAction)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(SleepTheme.primary)
            }

            if store.checklistItems.isEmpty {
                Text("Пункты будут повторяться в каждой записи.")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(SleepTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            } else {
                checklistBlock(
                    title: SleepItemCategory.habit.title,
                    tint: SleepTheme.primary,
                    items: store.items(in: .habit),
                    selection: $draft.selectedHabitIDs
                )

                checklistBlock(
                    title: SleepItemCategory.positive.title,
                    tint: SleepTheme.positive,
                    items: store.items(in: .positive),
                    selection: $draft.selectedPositiveIDs
                )

                checklistBlock(
                    title: SleepItemCategory.negative.title,
                    tint: SleepTheme.negative,
                    items: store.items(in: .negative),
                    selection: $draft.selectedNegativeIDs
                )
            }
        }
        .sleepCard()
    }

    @ViewBuilder
    private func checklistBlock(
        title: String,
        tint: Color,
        items: [SleepChecklistItem],
        selection: Binding<Set<UUID>>
    ) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(SleepTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                ForEach(items) { item in
                    ChecklistToggleRow(
                        title: item.title,
                        isOn: selection.wrappedValue.contains(item.id),
                        tint: tint
                    ) {
                        if selection.wrappedValue.contains(item.id) {
                            selection.wrappedValue.remove(item.id)
                        } else {
                            selection.wrappedValue.insert(item.id)
                        }
                    }
                }
            }
        }
    }

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Заметки")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(SleepTheme.textPrimary)

            ZStack(alignment: .topLeading) {
                if draft.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("Что заметил по этой ночи")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(SleepTheme.textSecondary)
                        .padding(.top, 18)
                        .padding(.leading, 16)
                }

                TextEditor(text: $draft.notes)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(SleepTheme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 120)
                    .padding(10)
            }
            .background(SleepTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(SleepTheme.border, lineWidth: 1)
            )
        }
        .sleepCard()
    }

    private var saveSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: saveAction) {
                Text(saveTitle)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(SleepTheme.primary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(!draft.isValid)
            .opacity(draft.isValid ? 1 : 0.5)

            if let saveFootnote {
                Text(saveFootnote)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(SleepTheme.positive)
            }
        }
    }
}
