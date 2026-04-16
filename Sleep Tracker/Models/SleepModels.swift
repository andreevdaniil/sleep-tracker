import Foundation

enum SleepItemCategory: String, Codable, CaseIterable, Identifiable {
    case habit
    case positive
    case negative

    var id: String { rawValue }

    var title: String {
        switch self {
        case .habit:
            return "Привычки"
        case .positive:
            return "Положительно влияло"
        case .negative:
            return "Негативно влияло"
        }
    }
}

struct SleepChecklistItem: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var category: SleepItemCategory
    var createdAt: Date

    init(id: UUID = UUID(), title: String, category: SleepItemCategory, createdAt: Date = .now) {
        self.id = id
        self.title = title
        self.category = category
        self.createdAt = createdAt
    }
}

struct SleepSelectionSnapshot: Identifiable, Codable, Hashable {
    let id: UUID
    let title: String
}

struct SleepSession: Identifiable, Codable, Hashable {
    let id: UUID
    var bedtime: Date
    var wakeTime: Date
    var morningState: Int
    var fallAsleepEase: Int
    var awakenings: Int
    var habits: [SleepSelectionSnapshot]
    var positiveFactors: [SleepSelectionSnapshot]
    var negativeFactors: [SleepSelectionSnapshot]
    var notes: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        bedtime: Date,
        wakeTime: Date,
        morningState: Int,
        fallAsleepEase: Int,
        awakenings: Int,
        habits: [SleepSelectionSnapshot],
        positiveFactors: [SleepSelectionSnapshot],
        negativeFactors: [SleepSelectionSnapshot],
        notes: String,
        createdAt: Date = .now
    ) {
        self.id = id
        self.bedtime = bedtime
        self.wakeTime = wakeTime
        self.morningState = morningState
        self.fallAsleepEase = fallAsleepEase
        self.awakenings = awakenings
        self.habits = habits
        self.positiveFactors = positiveFactors
        self.negativeFactors = negativeFactors
        self.notes = notes
        self.createdAt = createdAt
    }

    var duration: TimeInterval {
        max(wakeTime.timeIntervalSince(bedtime), 0)
    }

    var durationHours: Double {
        duration / 3600
    }
}

struct SleepSessionDraft {
    var bedtime: Date
    var wakeTime: Date
    var morningState: Int
    var fallAsleepEase: Int
    var awakenings: Int
    var selectedHabitIDs: Set<UUID>
    var selectedPositiveIDs: Set<UUID>
    var selectedNegativeIDs: Set<UUID>
    var notes: String

    init(referenceDate: Date = .now) {
        let calendar = Calendar.current
        let wake = calendar.date(bySettingHour: 7, minute: 30, second: 0, of: referenceDate) ?? referenceDate
        let previousDay = calendar.date(byAdding: .day, value: -1, to: wake) ?? wake.addingTimeInterval(-8 * 3600)
        let sleep = calendar.date(bySettingHour: 23, minute: 30, second: 0, of: previousDay) ?? wake.addingTimeInterval(-8 * 3600)

        bedtime = sleep
        wakeTime = wake
        morningState = 7
        fallAsleepEase = 7
        awakenings = 0
        selectedHabitIDs = []
        selectedPositiveIDs = []
        selectedNegativeIDs = []
        notes = ""
    }

    init(session: SleepSession) {
        bedtime = session.bedtime
        wakeTime = session.wakeTime
        morningState = session.morningState
        fallAsleepEase = session.fallAsleepEase
        awakenings = session.awakenings
        selectedHabitIDs = Set(session.habits.map(\.id))
        selectedPositiveIDs = Set(session.positiveFactors.map(\.id))
        selectedNegativeIDs = Set(session.negativeFactors.map(\.id))
        notes = session.notes
    }

    var duration: TimeInterval {
        max(wakeTime.timeIntervalSince(bedtime), 0)
    }

    var isValid: Bool {
        duration > 0 && duration <= 24 * 3600
    }
}

struct SleepStoreArchive: Codable {
    var sessions: [SleepSession]
    var checklistItems: [SleepChecklistItem]
}

enum SleepInsights {
    static func averageDurationHours(from sessions: [SleepSession]) -> Double? {
        average(for: sessions.map(\.durationHours))
    }

    static func averageAwakenings(from sessions: [SleepSession]) -> Double? {
        average(for: sessions.map { Double($0.awakenings) })
    }

    static func averageMorningState(from sessions: [SleepSession]) -> Double? {
        average(for: sessions.map { Double($0.morningState) })
    }

    static func averageFallAsleepEase(from sessions: [SleepSession]) -> Double? {
        average(for: sessions.map { Double($0.fallAsleepEase) })
    }

    static func averageBedtime(from sessions: [SleepSession]) -> Double? {
        circularAverageHour(for: sessions.map(\.bedtime))
    }

    static func averageWakeTime(from sessions: [SleepSession]) -> Double? {
        circularAverageHour(for: sessions.map(\.wakeTime))
    }

    static func hourValue(for date: Date) -> Double {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        let hour = Double(components.hour ?? 0)
        let minute = Double(components.minute ?? 0)
        return hour + minute / 60
    }

    static func timeString(from hourValue: Double) -> String {
        let minutes = Int((hourValue * 60).rounded()) % (24 * 60)
        let normalized = minutes >= 0 ? minutes : minutes + (24 * 60)
        let hour = normalized / 60
        let minute = normalized % 60
        return String(format: "%02d:%02d", hour, minute)
    }

    private static func average(for values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    private static func circularAverageHour(for dates: [Date]) -> Double? {
        guard !dates.isEmpty else { return nil }

        let daySeconds = 24.0 * 60.0 * 60.0
        let vectors = dates.map { date -> (Double, Double) in
            let seconds = hourValue(for: date) * 60.0 * 60.0
            let angle = 2.0 * Double.pi * (seconds / daySeconds)
            return (cos(angle), sin(angle))
        }

        let meanX = vectors.map(\.0).reduce(0, +) / Double(vectors.count)
        let meanY = vectors.map(\.1).reduce(0, +) / Double(vectors.count)
        let angle = atan2(meanY, meanX)
        let normalized = angle >= 0 ? angle : angle + 2.0 * Double.pi
        return normalized / (2.0 * Double.pi) * 24.0
    }
}
