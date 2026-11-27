import Foundation
import SwiftData
import DeepCore

/// One diver. Everyone on the phone gets their own PB, progress and training log.
@Model
final class UserProfile {
    var name: String = ""
    var isActive: Bool = false
    var colorIndex: Int = 0
    var createdAt: Date = Date()
    var hasOnboarded: Bool = false
    var acceptedSafety: Bool = false
    var xp: Int = 0
    var streak: Int = 0
    var bestStreak: Int = 0
    var lastPracticeDay: Date?
    var lessonsCompleted: Int = 0
    /// Longest open-ended hold ever, seconds. 0 = not measured yet.
    var pbSeconds: Double = 0
    /// Tier whose colours the app currently wears. Catches up with `rank` once a session closes.
    var themeTierRaw: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \LessonRecord.owner) var lessonRecords: [LessonRecord]? = []
    @Relationship(deleteRule: .cascade, inverse: \HoldRecord.owner) var holdRecords: [HoldRecord]? = []
    @Relationship(deleteRule: .cascade, inverse: \LoadLog.owner) var loadLogs: [LoadLog]? = []
    @Relationship(deleteRule: .cascade, inverse: \DeckItem.owner) var deckItems: [DeckItem]? = []

    init(name: String = "") { self.name = name }

    static let defaultPB: Double = 45

    var records: [LessonRecord] { lessonRecords ?? [] }
    var holds: [HoldRecord] { (holdRecords ?? []).sorted { $0.date < $1.date } }
    var loadEvents: [LoadEvent] { (loadLogs ?? []).map { LoadEvent(date: $0.date, intensity: $0.intensity, isLesson: $0.isLesson) } }
    var passedLessons: Set<String> { Set(records.filter(\.passed).map(\.lessonID)) }
    var rank: Rank { Rank.forXP(xp) }
    var themeTier: Tier { Tier(rawValue: themeTierRaw) ?? .landLubber }
    var hasPB: Bool { pbSeconds > 0 }
    /// What tables and holds are built from.
    var trainingPB: Double { hasPB ? pbSeconds : Self.defaultPB }
    var initial: String { name.trimmingCharacters(in: .whitespaces).first.map { String($0).uppercased() } ?? "?" }

    var currentStreak: Int { Streak.current(streak: streak, lastDay: lastPracticeDay, now: .now) }
    var practisedToday: Bool { lastPracticeDay.map { Calendar.current.isDateInToday($0) } ?? false }
    var totalHoldTime: Double { holds.map(\.seconds).reduce(0, +) }
    /// Practice deck, oldest first.
    var deck: [DeckItem] { (deckItems ?? []).sorted { $0.addedAt < $1.addedAt } }
}

@Model
final class LessonRecord {
    var lessonID: String = ""
    var bestScore: Int = 0
    var lastScore: Int = 0
    var passed: Bool = false
    var attempts: Int = 0
    var lastPlayed: Date = Date()
    var owner: UserProfile?

    init(lessonID: String) { self.lessonID = lessonID }
}

/// Every open-ended hold (static holds, PB attempts). Feeds the PB chart.
@Model
final class HoldRecord {
    var date: Date = Date()
    var seconds: Double = 0
    /// "lesson", "practice" or "test".
    var source: String = "practice"
    var wasPB: Bool = false
    var owner: UserProfile?

    init(seconds: Double, source: String, wasPB: Bool, date: Date = .now) {
        self.seconds = seconds; self.source = source; self.wasPB = wasPB; self.date = date
    }
}

/// One finished session and how hard it was. Feeds the training-load warnings.
@Model
final class LoadLog {
    var date: Date = Date()
    var intensityRaw: Int = 0
    var isLesson: Bool = false
    var owner: UserProfile?

    init(intensity: Intensity, isLesson: Bool, date: Date = .now) {
        intensityRaw = intensity.rawValue; self.isLesson = isLesson; self.date = date
    }

    var intensity: Intensity { Intensity(rawValue: intensityRaw) ?? .light }
}

/// A missed question or failed exercise, waiting in the practice deck.
@Model
final class DeckItem {
    var kindRaw: String = ""
    var variant: Int = 0
    var key: String = ""
    var addedAt: Date = Date()
    var misses: Int = 1
    var owner: UserProfile?

    init(_ ref: ExerciseRef) { kindRaw = ref.kind.rawValue; variant = ref.variant; key = ref.key }

    var ref: ExerciseRef? { ExerciseKind(rawValue: kindRaw).map { ExerciseRef($0, variant, key: key) } }
    func matches(_ r: ExerciseRef) -> Bool { r.kind.rawValue == kindRaw && r.variant == variant && r.key == key }
}

enum ModelSchema {
    static let all: [any PersistentModel.Type] = [UserProfile.self, LessonRecord.self, HoldRecord.self, LoadLog.self, DeckItem.self]
}
