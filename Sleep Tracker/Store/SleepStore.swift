import Foundation

@MainActor
final class SleepStore: ObservableObject {
    @Published private(set) var sessions: [SleepSession] = []
    @Published private(set) var checklistItems: [SleepChecklistItem] = []

    private let storageURL: URL

    init() {
        let fileManager = FileManager.default
        let baseURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let directory = baseURL.appendingPathComponent("SleepTracker", isDirectory: true)

        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        storageURL = directory.appendingPathComponent("sleep-data.json")

        load()
    }

    var sortedSessions: [SleepSession] {
        sessions.sorted { $0.wakeTime > $1.wakeTime }
    }

    func items(in category: SleepItemCategory) -> [SleepChecklistItem] {
        checklistItems
            .filter { $0.category == category }
            .sorted { $0.createdAt < $1.createdAt }
    }

    func session(id: UUID) -> SleepSession? {
        sessions.first { $0.id == id }
    }

    @discardableResult
    func upsertSession(from draft: SleepSessionDraft, editingID: UUID? = nil) -> Bool {
        guard draft.isValid else {
            return false
        }

        let session = SleepSession(
            id: editingID ?? UUID(),
            bedtime: draft.bedtime,
            wakeTime: draft.wakeTime,
            morningState: draft.morningState,
            fallAsleepEase: draft.fallAsleepEase,
            awakenings: draft.awakenings,
            habits: snapshots(from: draft.selectedHabitIDs),
            positiveFactors: snapshots(from: draft.selectedPositiveIDs),
            negativeFactors: snapshots(from: draft.selectedNegativeIDs),
            notes: draft.notes.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: editingID.flatMap { existingID in
                sessions.first(where: { $0.id == existingID })?.createdAt
            } ?? .now
        )

        if let editingID, let index = sessions.firstIndex(where: { $0.id == editingID }) {
            sessions[index] = session
        } else {
            sessions.append(session)
        }

        save()
        return true
    }

    func deleteSession(id: UUID) {
        sessions.removeAll { $0.id == id }
        save()
    }

    func deleteSessions(at offsets: IndexSet) {
        let ids = offsets.compactMap { sortedSessions.indices.contains($0) ? sortedSessions[$0].id : nil }
        ids.forEach(deleteSession(id:))
    }

    func addChecklistItem(title: String, category: SleepItemCategory) {
        let cleaned = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            return
        }

        let alreadyExists = checklistItems.contains {
            $0.category == category && $0.title.compare(cleaned, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }
        guard !alreadyExists else {
            return
        }

        checklistItems.append(SleepChecklistItem(title: cleaned, category: category))
        save()
    }

    func removeChecklistItems(at offsets: IndexSet, in category: SleepItemCategory) {
        let current = items(in: category)
        let idsToRemove = offsets.compactMap { current.indices.contains($0) ? current[$0].id : nil }
        checklistItems.removeAll { idsToRemove.contains($0.id) }
        save()
    }

    private func snapshots(from ids: Set<UUID>) -> [SleepSelectionSnapshot] {
        ids.compactMap { id in
            guard let item = checklistItems.first(where: { $0.id == id }) else {
                return nil
            }
            return SleepSelectionSnapshot(id: item.id, title: item.title)
        }
        .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: storageURL.path) else {
            return
        }

        do {
            let data = try Data(contentsOf: storageURL)
            let archive = try JSONDecoder().decode(SleepStoreArchive.self, from: data)
            sessions = archive.sessions
            checklistItems = archive.checklistItems
        } catch {
            sessions = []
            checklistItems = []
        }
    }

    private func save() {
        let archive = SleepStoreArchive(sessions: sessions, checklistItems: checklistItems)

        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(archive)
            try data.write(to: storageURL, options: .atomic)
        } catch {
            assertionFailure("Failed to save sleep data: \(error)")
        }
    }
}
