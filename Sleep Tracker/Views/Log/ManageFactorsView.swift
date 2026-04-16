import SwiftUI

struct ManageFactorsView: View {
    @EnvironmentObject private var store: SleepStore
    @Environment(\.dismiss) private var dismiss

    @State private var habitDraft = ""
    @State private var positiveDraft = ""
    @State private var negativeDraft = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                categorySection(
                    title: SleepItemCategory.habit.title,
                    subtitle: "Например: убрал телефон за 30 минут до сна.",
                    category: .habit,
                    tint: SleepTheme.primary,
                    text: $habitDraft
                )

                categorySection(
                    title: SleepItemCategory.positive.title,
                    subtitle: "Например: прогулка вечером.",
                    category: .positive,
                    tint: SleepTheme.positive,
                    text: $positiveDraft
                )

                categorySection(
                    title: SleepItemCategory.negative.title,
                    subtitle: "Например: вечером смотрел новости.",
                    category: .negative,
                    tint: SleepTheme.negative,
                    text: $negativeDraft
                )
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .scrollIndicators(.hidden)
        .sleepBackground()
        .navigationTitle("Свои пункты")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Готово") {
                    dismiss()
                }
            }
        }
    }

    private func categorySection(
        title: String,
        subtitle: String,
        category: SleepItemCategory,
        tint: Color,
        text: Binding<String>
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(SleepTheme.textPrimary)
                .lineLimit(1)

            Text(subtitle)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(SleepTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            if store.items(in: category).isEmpty {
                Text("Пока пусто")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(SleepTheme.textSecondary)
            } else {
                ForEach(store.items(in: category)) { item in
                    HStack(spacing: 12) {
                        Circle()
                            .fill(tint)
                            .frame(width: 10, height: 10)
                        Text(item.title)
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundStyle(SleepTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer()
                        Button(role: .destructive) {
                            remove(item)
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .font(.title3)
                                .foregroundStyle(SleepTheme.negative)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(SleepTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }

            HStack(spacing: 10) {
                TextField("Новый пункт", text: text)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .textInputAutocapitalization(.sentences)
                    .foregroundStyle(SleepTheme.textPrimary)

                Button("Добавить") {
                    store.addChecklistItem(title: text.wrappedValue, category: category)
                    text.wrappedValue = ""
                }
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(tint)
            }
        }
        .padding(18)
        .background(SleepTheme.surface, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(SleepTheme.border, lineWidth: 1)
        )
    }

    private func remove(_ item: SleepChecklistItem) {
        guard let index = store.items(in: item.category).firstIndex(of: item) else {
            return
        }
        store.removeChecklistItems(at: IndexSet(integer: index), in: item.category)
    }
}
