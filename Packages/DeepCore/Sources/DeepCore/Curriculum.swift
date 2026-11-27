import Foundation

public struct Lesson: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    /// One line shown before the lesson starts: what it trains.
    public let goal: String
    public let items: [ExerciseRef]
    public let isCheckpoint: Bool

    public var passThreshold: Int { isCheckpoint ? 70 : 60 }
    /// The hardest thing in the lesson decides how much it counts toward today's training load.
    public var intensity: Intensity { items.map(\.intensity).max() ?? .light }
    public var hasBreathHold: Bool { items.contains { $0.kind.isBreathHold } }

    public func exercises(pb: Double) -> [Exercise] { items.map { ExerciseFactory.make($0, pb: pb) } }
}

public struct LessonUnit: Identifiable, Equatable, Sendable {
    public let id: Int
    public let title: String
    public let subtitle: String
    public let symbol: String
    public let lessons: [Lesson]
}

/// The lesson path. Order = difficulty. Add units at the end to extend it.
public enum Curriculum {
    private static func L(_ id: String, _ title: String, _ goal: String, _ items: [ExerciseRef], checkpoint: Bool = false) -> Lesson {
        Lesson(id: id, title: title, goal: goal, items: items, isCheckpoint: checkpoint)
    }

    public static let units: [LessonUnit] = [
        LessonUnit(id: 1, title: "Surface", subtitle: "Learn to breathe like a diver.", symbol: "sun.horizon.fill", lessons: [
            L("u1l1", "Hello, breath", "Find out what this is all about and take your first slow breaths.",
              [.card("welcome"), .belly(0), .quiz("urge")]),
            L("u1l2", "Belly first", "Breathe with your diaphragm: belly, then ribs, then chest.",
              [.card("diaphragm"), .belly(1), .quiz("belly")]),
            L("u1l3", "Slow exhale", "Use long exhales to slow your heart down.",
              [.card("relaxation"), .relax(0), .quiz("relax")]),
            L("u1l4", "First hold", "A gentle hold, well inside your comfort zone.",
              [.card("final-breath"), .hold(40), .quiz("final")]),
            L("u1l5", "Recovery breaths", "Learn the breaths divers take after every hold.",
              [.card("recovery"), .recovery, .hold(40), .quiz("recovery")]),
            L("u1l6", "Surface check", "Calm breathing and an easy hold to finish the unit.",
              [.belly(1), .hold(50), .quiz("final")], checkpoint: true),
        ]),
        LessonUnit(id: 2, title: "Safety First", subtitle: "The rules that keep breath-holders alive.", symbol: "exclamationmark.shield.fill", lessons: [
            L("u2l1", "Dry land only", "Why every exercise here happens on land.",
              [.card("never-water"), .card("sit-down"), .quiz("where")]),
            L("u2l2", "Blackout", "Understand the danger you can't feel coming.",
              [.card("blackout"), .quiz("blackout"), .coherent(0)]),
            L("u2l3", "No overbreathing", "Why fast breathing before a hold is a trap.",
              [.card("no-hyperventilation"), .quiz("hyperventilate"), .relax(0)]),
            L("u2l4", "Know when to stop", "The warning signs, and what to do.",
              [.card("stop-signs"), .quiz("stop"), .box(0)]),
            L("u2l5", "Who should be careful", "When to ask a doctor first.",
              [.card("medical"), .quiz("medical"), .card("buddy"), .quiz("buddy")]),
            L("u2l6", "Safety check", "Show you know the rules.",
              [.quiz("where"), .quiz("blackout"), .quiz("hyperventilate"), .quiz("stop"), .quiz("watch")], checkpoint: true),
        ]),
        LessonUnit(id: 3, title: "Calm Mind", subtitle: "Breathing patterns that switch your body to low power.", symbol: "leaf.fill", lessons: [
            L("u3l1", "Box breathing", "Four equal sides. Smooth corners.",
              [.card("box"), .box(0), .quiz("box")]),
            L("u3l2", "Longer box", "More rounds of box breathing.",
              [.box(1), .hold(50)]),
            L("u3l3", "4-7-8", "A gentle hold with a long exhale.",
              [.card("478"), .fourSevenEight(0), .relax(1)]),
            L("u3l4", "Coherent breathing", "Five and a half breaths a minute.",
              [.card("coherent"), .coherent(1)]),
            L("u3l5", "Calm, then hold", "Breathe yourself calm, then hold.",
              [.relax(1), .hold(50), .recovery]),
            L("u3l6", "Calm check", "Bigger boxes and a relaxed hold.",
              [.box(2), .hold(55), .quiz("relax")], checkpoint: true),
        ]),
        LessonUnit(id: 4, title: "Static Basics", subtitle: "Longer holds, lying still and relaxed.", symbol: "timer", lessons: [
            L("u4l1", "Body scan", "Give your mind a job while you hold.",
              [.card("body-scan"), .hold(50), .quiz("tension")]),
            L("u4l2", "Contractions", "Meet the twitchy belly. It's normal.",
              [.card("contractions"), .hold(60), .quiz("contractions")]),
            L("u4l3", "Two holds", "Notice how the second hold feels.",
              [.relax(0), .hold(50), .hold(60)]),
            L("u4l4", "Mind games", "Distract yourself and let time pass.",
              [.card("distraction"), .hold(65)]),
            L("u4l5", "Timing matters", "When and how to train.",
              [.card("no-food"), .quiz("meal"), .hold(60)]),
            L("u4l6", "Static check", "A solid hold at 70% of your best.",
              [.coherent(0), .hold(70), .recovery], checkpoint: true),
        ]),
        LessonUnit(id: 5, title: "CO₂ Tolerance", subtitle: "Get comfortable with the urge to breathe.", symbol: "flame.fill", lessons: [
            L("u5l1", "What's a CO₂ table?", "Same holds, shorter rests.",
              [.card("co2-vs-o2"), .quiz("co2table"), .co2(0)]),
            L("u5l2", "Mini CO₂ table", "Four rounds. Stay loose as the rests shrink.",
              [.relax(0), .co2(0)]),
            L("u5l3", "Six rounds", "A longer CO₂ table.",
              [.co2(1), .quiz("contractions")]),
            L("u5l4", "Rest day rules", "Why one table a day is enough.",
              [.card("one-table"), .quiz("tables-day"), .box(1)]),
            L("u5l5", "Full CO₂ table", "Eight rounds, rests from 2:00 down to 0:15.",
              [.coherent(0), .co2(2)]),
            L("u5l6", "CO₂ check", "Finish a full table.",
              [.co2(2)], checkpoint: true),
        ]),
        LessonUnit(id: 6, title: "O₂ Tolerance", subtitle: "Train your body to cope with less oxygen.", symbol: "bubbles.and.sparkles.fill", lessons: [
            L("u6l1", "What's an O₂ table?", "Same rests, longer holds.",
              [.quiz("o2table"), .o2(0)]),
            L("u6l2", "The spleen trick", "Why later holds can feel easier.",
              [.card("spleen"), .quiz("spleen"), .relax(1)]),
            L("u6l3", "Six-round O₂", "Holds grow to 70% of your best.",
              [.coherent(0), .o2(1)]),
            L("u6l4", "Plateaus", "Progress comes in jumps.",
              [.card("plateaus"), .quiz("plateau"), .hold(60)]),
            L("u6l5", "Full O₂ table", "Eight rounds up to 80% of your best.",
              [.relax(0), .o2(2)]),
            L("u6l6", "O₂ check", "Finish a full O₂ table.",
              [.o2(2)], checkpoint: true),
        ]),
        LessonUnit(id: 7, title: "Dive Reflex", subtitle: "Unlock your body's built-in diving mode.", symbol: "heart.fill", lessons: [
            L("u7l1", "Mammalian dive reflex", "How your heart slows when you hold.",
              [.card("dive-reflex"), .quiz("reflex"), .hold(60)]),
            L("u7l2", "Testing your best", "When and how to do a max attempt.",
              [.card("pb-tests"), .quiz("pb"), .box(1)]),
            L("u7l3", "Personal best", "Your first max attempt in the path.",
              [.coherent(0), .maxHold]),
            L("u7l4", "Long and calm", "A long hold after deep relaxation.",
              [.fourSevenEight(1), .hold(75)]),
            L("u7l5", "The real champions", "Meet the animals at the top of the ranks.",
              [.card("animals"), .quiz("animal"), .card("records"), .quiz("record")]),
            L("u7l6", "Reflex check", "Two strong holds.",
              [.relax(1), .hold(70), .hold(80)], checkpoint: true),
        ]),
        LessonUnit(id: 8, title: "Train Like a Pro", subtitle: "Harder tables and a weekly rhythm.", symbol: "figure.open.water.swim", lessons: [
            L("u8l1", "Little and often", "Plan a week of training.",
              [.card("consistency"), .quiz("tables-day"), .coherent(1)]),
            L("u8l2", "Hard CO₂", "Full table with longer holds.",
              [.relax(0), .co2(3)]),
            L("u8l3", "Easy day", "Breathing only. Rest is training.",
              [.box(3), .coherent(1)]),
            L("u8l4", "Full O₂ again", "Holds up to 80% of your best.",
              [.coherent(0), .o2(2)]),
            L("u8l5", "Into the water?", "What to learn before you ever hold in water.",
              [.card("buddy"), .card("equalise"), .card("course"), .quiz("water-next")]),
            L("u8l6", "Pro check", "A new personal-best attempt.",
              [.coherent(0), .maxHold], checkpoint: true),
        ]),
        LessonUnit(id: 9, title: "The Deep", subtitle: "Long holds and full tables. Where the whales live.", symbol: "water.waves", lessons: [
            L("u9l1", "Deep calm", "Long relaxation, long hold.",
              [.relax(2), .hold(80), .recovery]),
            L("u9l2", "CO₂ marathon", "The hardest CO₂ table.",
              [.box(2), .co2(3)]),
            L("u9l3", "Easy day", "Breathing and a light hold.",
              [.fourSevenEight(1), .hold(50)]),
            L("u9l4", "O₂ marathon", "Full O₂ table.",
              [.coherent(1), .o2(2)]),
            L("u9l5", "Safety refresher", "The rules never change.",
              [.quiz("blackout"), .quiz("hyperventilate"), .quiz("buddy"), .quiz("stop")]),
            L("u9l6", "Abyss check", "Your best hold yet.",
              [.relax(2), .maxHold], checkpoint: true),
        ]),
    ]

    public static let allLessons: [Lesson] = units.flatMap(\.lessons)

    public static func lesson(id: String) -> Lesson? { allLessons.first { $0.id == id } }
    public static func unit(of lessonID: String) -> LessonUnit? { units.first { $0.lessons.contains { $0.id == lessonID } } }

    /// Lessons unlock one by one: the first is open, each later one opens when the one before it is passed.
    public static func isUnlocked(_ id: String, passed: Set<String>) -> Bool {
        guard let i = allLessons.firstIndex(where: { $0.id == id }) else { return false }
        return i == 0 || passed.contains(allLessons[i - 1].id) || passed.contains(id)
    }
}
