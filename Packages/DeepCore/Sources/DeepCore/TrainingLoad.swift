import Foundation

/// One finished session, for working out how hard today has been.
public struct LoadEvent: Equatable, Sendable {
    public var date: Date
    public var intensity: Intensity
    public var isLesson: Bool

    public init(date: Date, intensity: Intensity, isLesson: Bool) {
        self.date = date; self.intensity = intensity; self.isLesson = isLesson
    }
}

public struct LoadWarning: Equatable, Sendable {
    public enum Level: Int, Comparable, Sendable {
        /// "Think about it." Continue is the second button.
        case caution
        /// "Really, rest." Continue is a small text button.
        case stop
        public static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
    }
    public var level: Level
    public var title: String
    public var message: String
    public var symbol: String
}

/// How taxing today has been, and when to warn before starting another session.
/// Warnings never block: you can always continue. They make you stop and think.
public enum TrainingLoad {
    public enum Status: Int, Comparable, Sendable {
        case fresh, warm, heavy, done
        public static func < (a: Status, b: Status) -> Bool { a.rawValue < b.rawValue }
        public var title: String { ["Fresh", "Warmed up", "Heavy day", "Done for today"][rawValue] }
        public var message: String {
            [
                "Nothing hard yet today. Any session is fine.",
                "A good amount of training. One more hard session is OK.",
                "You've trained hard. Breathing exercises only from here.",
                "That's plenty for today. Rest is when you get better.",
            ][rawValue]
        }
    }

    /// Lessons this close together count as one sitting.
    public static let sittingWindow: TimeInterval = 45 * 60
    public static let lessonsBeforeBreak = 4
    /// Load points for the day: moderate 1, hard 2, max 3.
    public static let warmPoints = 2
    public static let heavyPoints = 4
    public static let donePoints = 6
    public static let maxLessonsPerDay = 8

    public static func today(_ events: [LoadEvent], now: Date, calendar: Calendar = .current) -> [LoadEvent] {
        events.filter { calendar.isDate($0.date, inSameDayAs: now) && $0.date <= now }
    }

    public static func points(_ events: [LoadEvent], now: Date, calendar: Calendar = .current) -> Int {
        today(events, now: now, calendar: calendar).map(\.intensity.points).reduce(0, +)
    }

    public static func status(_ events: [LoadEvent], now: Date, calendar: Calendar = .current) -> Status {
        let p = points(events, now: now, calendar: calendar)
        let t = today(events, now: now, calendar: calendar)
        let tables = t.filter { $0.intensity >= .hard }.count
        if p >= donePoints || tables >= 2 { return .done }
        if p >= heavyPoints { return .heavy }
        if p >= warmPoints || t.count >= 3 { return .warm }
        return .fresh
    }

    /// 0…1 for a load meter.
    public static func fill(_ events: [LoadEvent], now: Date, calendar: Calendar = .current) -> Double {
        min(1, Double(points(events, now: now, calendar: calendar)) / Double(donePoints))
    }

    /// Shown before starting a session of `intensity`. nil = go ahead.
    public static func warningBeforeStarting(_ intensity: Intensity, events: [LoadEvent], now: Date,
                                             calendar: Calendar = .current) -> LoadWarning? {
        let t = today(events, now: now, calendar: calendar)
        let p = t.map(\.intensity.points).reduce(0, +)
        let tables = t.filter { $0.intensity == .hard }.count
        let maxRecent = events.contains { $0.intensity == .max && now.timeIntervalSince($0.date) < 20 * 3600 && $0.date <= now }
        let lessons = t.filter(\.isLesson).count

        if intensity == .max && maxRecent {
            return LoadWarning(level: .stop, title: "One max attempt a day",
                               message: "You did a personal-best attempt in the last 20 hours. Max holds are hard on your body, and a tired body gives a shorter hold anyway. Try again tomorrow.",
                               symbol: "flag.checkered")
        }
        if intensity >= .hard && tables >= 2 {
            return LoadWarning(level: .stop, title: "Two tables already",
                               message: "You've done two tables today. A third won't make you better, only more tired. Have a rest and come back tomorrow.",
                               symbol: "hand.raised.fill")
        }
        if intensity >= .moderate && p >= donePoints {
            return LoadWarning(level: .stop, title: "You've trained hard today",
                               message: "Today's breath-hold load is already high. More holds now raise the risk of dizziness and won't add progress. Breathing exercises are still fine.",
                               symbol: "battery.25percent")
        }
        if intensity >= .hard && tables == 1 {
            return LoadWarning(level: .caution, title: "Second table today?",
                               message: "You already finished a table today. Experts suggest one table a day, alternating CO₂ and O₂. If you continue, keep it relaxed and stop at the first sign of dizziness.",
                               symbol: "tablecells.fill")
        }
        if intensity >= .moderate && p >= heavyPoints {
            return LoadWarning(level: .caution, title: "Heavy day",
                               message: "You've already done a lot of breath holding today. Consider an easy breathing session instead.",
                               symbol: "gauge.with.dots.needle.67percent")
        }
        if lessons >= maxLessonsPerDay {
            return LoadWarning(level: .caution, title: "That's a lot of lessons",
                               message: "You've done \(lessons) lessons today. Amazing focus! Your body adapts while you rest, so a break now will help more than another lesson.",
                               symbol: "cup.and.saucer.fill")
        }
        return nil
    }

    /// After a lesson: suggest a breather when several lessons came back to back.
    public static func suggestsBreak(_ events: [LoadEvent], now: Date) -> Bool {
        events.filter { $0.isLesson && now.timeIntervalSince($0.date) <= sittingWindow && $0.date <= now }.count >= lessonsBeforeBreak
    }
}
