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
    /// Reading and quizzes only: nothing that taxes the body.
    public var isTheory: Bool { items.allSatisfy { $0.kind == .card || $0.kind == .quiz } }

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

    /// Display order. Unit numbers on screen follow this order; lesson ids never change, so progress survives reordering.
    public static let units: [LessonUnit] = {
        let list = rawUnits
        return list.enumerated().map { i, u in LessonUnit(id: i + 1, title: u.title, subtitle: u.subtitle, symbol: u.symbol, lessons: u.lessons) }
    }()

    /// Every quiz needs its tip card earlier in the same lesson. Only checkpoints and these reviews may ask about earlier lessons.
    public static let reviewLessons: Set<String> = ["u9l5"]

    private static let rawUnits: [LessonUnit] = [
        LessonUnit(id: 0, title: "Surface", subtitle: "Learn to breathe like a diver.", symbol: "sun.horizon.fill", lessons: [
            L("u1l1", "Hello, breath", "Find out what this is all about and take your first slow breaths.",
              [.card("welcome"), .card("urge"), .quiz("urge"), .belly(0)]),
            L("u1l2", "Belly first", "Breathe with your diaphragm: belly, then ribs, then chest.",
              [.card("diaphragm"), .quiz("belly"), .belly(1)]),
            L("u1l3", "Slow exhale", "Use long exhales to slow your heart down.",
              [.card("relaxation"), .quiz("relax"), .relax(0)]),
            L("u1l4", "First hold", "A gentle hold, well inside your comfort zone.",
              [.card("final-breath"), .quiz("final"), .hold(40)]),
            L("u1l5", "Recovery breaths", "Learn the breaths divers take after every hold.",
              [.card("recovery"), .quiz("recovery"), .recovery, .hold(40)]),
            L("u1l6", "Surface check", "Calm breathing and an easy hold to finish the unit.",
              [.quiz("final"), .belly(1), .hold(50)], checkpoint: true),
        ]),
        LessonUnit(id: 0, title: "Safety First", subtitle: "The rules that keep breath-holders alive.", symbol: "exclamationmark.shield.fill", lessons: [
            L("u2l1", "Dry land only", "Why every exercise here happens on land.",
              [.card("never-water"), .card("sit-down"), .quiz("where")]),
            L("u2l2", "Blackout", "Understand the danger you can't feel coming.",
              [.card("blackout"), .quiz("blackout"), .coherent(0)]),
            L("u2l3", "No overbreathing", "Why fast breathing before a hold is a trap.",
              [.card("no-hyperventilation"), .quiz("hyperventilate"), .relax(0)]),
            L("u2l4", "Know when to stop", "The warning signs, and what to do.",
              [.card("stop-signs"), .quiz("stop"), .box(0)]),
            L("u2l5", "Who should be careful", "When to ask a doctor, and the golden rule of buddies.",
              [.card("medical"), .quiz("medical"), .card("buddy"), .quiz("buddy")]),
            L("u2l6", "Safety check", "Show you know the rules.",
              [.quiz("where"), .quiz("blackout"), .quiz("hyperventilate"), .quiz("stop"), .quiz("watch")], checkpoint: true),
        ]),
        LessonUnit(id: 0, title: "Calm Mind", subtitle: "Breathing patterns that switch your body to low power.", symbol: "leaf.fill", lessons: [
            L("u3l1", "Box breathing", "Four equal sides. Smooth corners.",
              [.card("box"), .quiz("box"), .box(0)]),
            L("u3l2", "Longer box", "More rounds of box breathing.",
              [.box(1), .hold(50)]),
            L("u3l3", "4-7-8", "A gentle hold with a long exhale.",
              [.card("478"), .fourSevenEight(0), .relax(1)]),
            L("u3l4", "Coherent breathing", "Five and a half breaths a minute.",
              [.card("coherent"), .coherent(1)]),
            L("u3l5", "Calm, then hold", "Breathe yourself calm, then hold.",
              [.relax(1), .hold(50), .recovery]),
            L("u3l6", "Calm check", "Bigger boxes and a relaxed hold.",
              [.quiz("relax"), .box(2), .hold(55)], checkpoint: true),
        ]),
        LessonUnit(id: 0, title: "Mind Over Matter", subtitle: "The psychology of holding your breath. Reading only.", symbol: "brain.head.profile", lessons: [
            L("m1l1", "An alarm, not damage", "What the urge to breathe really is.",
              [.card("alarm"), .quiz("alarm"), .card("time-sense"), .quiz("time-sense")]),
            L("m1l2", "The phases of a hold", "Easy phase, struggle phase, and when to stop.",
              [.card("phases"), .quiz("phases")]),
            L("m1l3", "The fear loop", "How worry eats oxygen, and how to stop it.",
              [.card("fear-loop"), .quiz("fear-loop"), .card("acceptance"), .quiz("acceptance")]),
            L("m1l4", "See it first", "Visualisation and kind self-talk.",
              [.card("visualise"), .quiz("visualise"), .card("self-talk"), .quiz("self-talk")]),
            L("m1l5", "Ego is the enemy", "Why the best divers always stop early.",
              [.card("ego"), .quiz("ego"), .card("process-goals"), .quiz("process-goals")]),
            L("m1l6", "Mind check", "Show what you've learned about the mind.",
              [.quiz("alarm"), .quiz("phases"), .quiz("fear-loop"), .quiz("ego")], checkpoint: true),
        ]),
        LessonUnit(id: 0, title: "Static Basics", subtitle: "Longer holds, lying still and relaxed.", symbol: "timer", lessons: [
            L("u4l1", "Body scan", "Give your mind a job while you hold.",
              [.card("body-scan"), .quiz("tension"), .hold(50)]),
            L("u4l2", "Contractions", "Meet the twitchy belly. It's normal.",
              [.card("contractions"), .quiz("contractions"), .hold(60)]),
            L("u4l3", "Two holds", "Notice how the second hold feels.",
              [.relax(0), .hold(50), .hold(60)]),
            L("u4l4", "Mind games", "Distract yourself and let time pass.",
              [.card("distraction"), .hold(65)]),
            L("u4l5", "Timing matters", "When and how to train.",
              [.card("no-food"), .quiz("meal"), .hold(60)]),
            L("u4l6", "Static check", "A solid hold at 70% of your best.",
              [.coherent(0), .hold(70), .recovery], checkpoint: true),
        ]),
        LessonUnit(id: 0, title: "CO₂ Tolerance", subtitle: "Get comfortable with the urge to breathe.", symbol: "flame.fill", lessons: [
            L("u5l1", "What's a CO₂ table?", "Same holds, shorter rests.",
              [.card("co2-vs-o2"), .quiz("co2table"), .co2(0)]),
            L("u5l2", "Mini CO₂ table", "Four rounds. Stay loose as the rests shrink.",
              [.relax(0), .co2(0)]),
            L("u5l3", "Six rounds", "A longer CO₂ table, and how to get through it.",
              [.card("table-tips"), .quiz("table-tips"), .co2(1)]),
            L("u5l4", "Rest day rules", "Why one table a day is enough.",
              [.card("one-table"), .quiz("tables-day"), .box(1)]),
            L("u5l5", "Full CO₂ table", "Eight rounds, rests from 2:00 down to 0:15.",
              [.coherent(0), .co2(2)]),
            L("u5l6", "CO₂ check", "Finish a full table.",
              [.quiz("co2table"), .co2(2)], checkpoint: true),
        ]),
        LessonUnit(id: 0, title: "O₂ Tolerance", subtitle: "Train your body to cope with less oxygen.", symbol: "bubbles.and.sparkles.fill", lessons: [
            L("u6l1", "What's an O₂ table?", "Same rests, longer holds.",
              [.card("co2-vs-o2"), .quiz("o2table"), .o2(0)]),
            L("u6l2", "The spleen trick", "Why later holds can feel easier.",
              [.card("spleen"), .quiz("spleen"), .relax(1)]),
            L("u6l3", "Six-round O₂", "Holds grow to 70% of your best.",
              [.coherent(0), .o2(1)]),
            L("u6l4", "Plateaus", "Progress comes in jumps.",
              [.card("plateaus"), .quiz("plateau"), .hold(60)]),
            L("u6l5", "Full O₂ table", "Eight rounds up to 80% of your best.",
              [.relax(0), .o2(2)]),
            L("u6l6", "O₂ check", "Finish a full O₂ table.",
              [.quiz("o2table"), .o2(2)], checkpoint: true),
        ]),
        LessonUnit(id: 0, title: "Water Safety", subtitle: "Staying alive in and around water. Reading only.", symbol: "lifepreserver.fill", lessons: [
            L("w1l1", "Why water is different", "Breath-hold games, alcohol, and shallow water blackout.",
              [.card("pool-games"), .quiz("pool-games"), .card("alcohol"), .quiz("alcohol")]),
            L("w1l2", "Drowning is silent", "Spot someone in trouble.",
              [.card("silent"), .quiz("silent")]),
            L("w1l3", "Rip currents", "Spot them, and escape them.",
              [.card("rips"), .quiz("rips"), .card("flags"), .quiz("flags")]),
            L("w1l4", "Cold water shock", "The first minute, and the 1-10-1 rule.",
              [.card("cold-shock"), .quiz("cold-shock"), .card("float"), .quiz("float")]),
            L("w1l5", "Helping someone", "Call, reach, throw, and why CPR matters.",
              [.card("reach-throw"), .quiz("reach-throw"), .card("cpr"), .quiz("cpr")]),
            L("w1l6", "Water safety check", "Show you'd keep yourself and others safe.",
              [.quiz("pool-games"), .quiz("silent"), .quiz("rips"), .quiz("cold-shock"), .quiz("reach-throw")], checkpoint: true),
        ]),
        LessonUnit(id: 0, title: "Dive Reflex", subtitle: "Unlock your body's built-in diving mode.", symbol: "heart.fill", lessons: [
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
              [.quiz("reflex"), .relax(1), .hold(70), .hold(80)], checkpoint: true),
        ]),
        LessonUnit(id: 0, title: "Train Like a Pro", subtitle: "Harder tables and a weekly rhythm.", symbol: "figure.open.water.swim", lessons: [
            L("u8l1", "Little and often", "Plan a week of training.",
              [.card("little-often"), .quiz("little-often"), .coherent(1)]),
            L("u8l2", "Hard CO₂", "Full table with longer holds.",
              [.relax(0), .co2(3)]),
            L("u8l3", "Easy day", "Breathing only. Rest is training.",
              [.box(3), .coherent(1)]),
            L("u8l4", "Full O₂ again", "Holds up to 80% of your best.",
              [.coherent(0), .o2(2)]),
            L("u8l5", "Into the water?", "What to learn before you ever hold in water.",
              [.card("buddy"), .card("course"), .quiz("water-next")]),
            L("u8l6", "Pro check", "A new personal-best attempt.",
              [.coherent(0), .maxHold], checkpoint: true),
        ]),
        LessonUnit(id: 0, title: "Ocean Smarts", subtitle: "Useful know-how for your first real dives. Reading only.", symbol: "eyeglasses", lessons: [
            L("o1l1", "Mask and snorkel", "Gear that fits and works.",
              [.card("snorkel"), .quiz("snorkel")]),
            L("o1l2", "Kick from the hips", "Move further for less oxygen.",
              [.card("fins"), .quiz("fins")]),
            L("o1l3", "Float at the surface", "Why freedivers never overweight.",
              [.card("weighting"), .quiz("weighting")]),
            L("o1l4", "Read the sea", "Conditions and hydration.",
              [.card("conditions"), .quiz("conditions"), .card("hydration"), .quiz("hydration")]),
            L("o1l5", "Ears and reefs", "Equalising, and respecting ocean life.",
              [.card("equalise"), .quiz("equalise"), .card("reef"), .quiz("reef")]),
            L("o1l6", "Ocean check", "Show you're ready to learn in the water.",
              [.quiz("snorkel"), .quiz("weighting"), .quiz("conditions"), .quiz("equalise")], checkpoint: true),
        ]),
        LessonUnit(id: 0, title: "The Deep", subtitle: "Long holds and full tables. Where the whales live.", symbol: "water.waves", lessons: [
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

/// Missed questions and failed exercises, collected for review.
public enum PracticeDeck {
    public static let lessonID = "deck"
    /// How many deck items one review takes on.
    public static let perReview = 6

    /// A quiz you got wrong, or a timed exercise you scored under this on, goes into the deck.
    public static let failBelow = 60

    public static func shouldAdd(_ ref: ExerciseRef, score: Int) -> Bool {
        switch ref.kind {
        case .card: false
        case .quiz: score < 100
        default: score < failBelow
        }
    }

    /// Builds a review lesson from deck items (oldest first).
    /// Every quiz is preceded by its teaching card, and at most one hard session (table or max hold) is included.
    public static func review(_ refs: [ExerciseRef]) -> Lesson? {
        var items: [ExerciseRef] = []
        var taught: Set<String> = []
        var hardUsed = false
        var taken = 0
        for ref in refs where taken < perReview {
            if ref.intensity >= .hard || ref.kind == .maxHold {
                if hardUsed { continue }
                hardUsed = true
            }
            if ref.kind == .quiz, let q = Content.quiz(ref.key), !taught.contains(q.tip) {
                items.append(.card(q.tip))
                taught.insert(q.tip)
            }
            items.append(ref)
            taken += 1
        }
        guard taken > 0 else { return nil }
        return Lesson(id: lessonID, title: "Practice deck", goal: "Go over the questions and exercises you missed. Get one right and it leaves the deck.",
                      items: items, isCheckpoint: false)
    }
}
