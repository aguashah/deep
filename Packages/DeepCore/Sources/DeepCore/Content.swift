import Foundation

public enum TipCategory: String, CaseIterable, Sendable {
    case safety, basics, technique, science, training, ocean

    public var title: String {
        switch self {
        case .safety: "Safety"
        case .basics: "Basics"
        case .technique: "Technique"
        case .science: "Science"
        case .training: "Training"
        case .ocean: "Into the ocean"
        }
    }
    public var symbol: String {
        switch self {
        case .safety: "exclamationmark.shield.fill"
        case .basics: "lungs.fill"
        case .technique: "figure.mind.and.body"
        case .science: "atom"
        case .training: "calendar"
        case .ocean: "water.waves"
        }
    }
}

public struct Tip: Identifiable, Equatable, Sendable {
    public let id: String
    public let category: TipCategory
    public let title: String
    public let summary: String
    /// Short paragraphs, shown as separate blocks.
    public let body: [String]
    public let symbol: String
}

public struct QuizQuestion: Identifiable, Equatable, Sendable {
    public let id: String
    public let prompt: String
    public let options: [String]
    public let answer: Int
    public let explanation: String
}

public enum Content {
    public static func tip(_ id: String) -> Tip? { tips.first { $0.id == id } }
    public static func quiz(_ id: String) -> QuizQuestion? { quizzes.first { $0.id == id } }
    public static func tips(in c: TipCategory) -> [Tip] { tips.filter { $0.category == c } }

    // MARK: Tips (also used as lesson cards)

    public static let tips: [Tip] = [
        // Safety
        Tip(id: "never-water", category: .safety, title: "Dry land only",
            summary: "Every exercise in this app is for land. Never in, under or near water.",
            body: ["Breath-hold training can end in a blackout: you pass out without warning. On a couch that's harmless. In water, even a bathtub, it can kill you.",
                   "So: no holds in the pool, the bath, the sea or the shower. No holds while driving, standing, walking near stairs or doing anything where fainting would hurt.",
                   "Want to hold your breath in water? Take a freediving course and always dive with a trained buddy."],
            symbol: "drop.triangle.fill"),
        Tip(id: "sit-down", category: .safety, title: "Sit or lie down",
            summary: "Always train sitting or lying somewhere soft.",
            body: ["A bed, a couch or a mat on the floor is perfect. If you ever get light-headed, you're already in a safe spot.",
                   "Lying on your back is the most relaxed position and usually gives the longest holds."],
            symbol: "bed.double.fill"),
        Tip(id: "blackout", category: .safety, title: "Blackout comes without warning",
            summary: "Low oxygen doesn't hurt. That's exactly why it's dangerous.",
            body: ["Your urge to breathe comes from rising CO₂, not falling oxygen. Oxygen can drop to blackout level while you still feel fine.",
                   "Divers who black out usually say they felt good right before. That's why the rule is never alone in water, and why you should stop a hold well before you feel strange.",
                   "Warning signs to stop at once: tingling, tunnel vision, dizziness, feeling 'floaty' or confused."],
            symbol: "eye.slash.fill"),
        Tip(id: "no-hyperventilation", category: .safety, title: "Don't hyperventilate",
            summary: "Fast, deep breathing before a hold feels like it helps. It's a trap.",
            body: ["Overbreathing blows off CO₂. Your blood oxygen is already near 100%, so it barely rises. You just remove the alarm that tells you to breathe.",
                   "Result: a longer hold that feels easy, and a much higher chance of blacking out. Before every hold in this app you breathe slowly and calmly instead."],
            symbol: "wind"),
        Tip(id: "stop-signs", category: .safety, title: "When to stop",
            summary: "Stop the hold, or the whole session, if anything feels off.",
            body: ["Stop the hold right away: tingling lips or fingers, dizziness, vision narrowing, a headache, chest pain, feeling confused.",
                   "Stop the session for today: you feel unwell, your holds are getting shorter, you have a cold or blocked nose, or you've already done a hard table.",
                   "There's no prize for pushing through. Tomorrow's hold will be better."],
            symbol: "hand.raised.fill"),
        Tip(id: "medical", category: .safety, title: "Check with a doctor",
            summary: "Breath holds aren't for everyone.",
            body: ["Ask a doctor first if you are pregnant, have a heart or lung condition, high blood pressure, epilepsy or a history of fainting, or take medication that affects breathing or heart rate.",
                   "This app is a training tool, not medical advice."],
            symbol: "cross.case.fill"),
        Tip(id: "buddy", category: .safety, title: "One up, one down",
            summary: "The golden rule of freediving.",
            body: ["In water, one diver goes down while the buddy watches from the surface, ready to help. You never dive at the same time.",
                   "The buddy watches for at least 30 seconds after the diver surfaces: most blackouts happen in the first moments after coming up.",
                   "A freediving course (AIDA, Molchanovs, PADI or SSI) teaches you to be a good buddy. It's the best thing you can do before you ever train in water."],
            symbol: "person.2.fill"),

        // Basics
        Tip(id: "welcome", category: .basics, title: "Why train your breath?",
            summary: "A longer hold is mostly a calmer body and a calmer mind.",
            body: ["Most people can hold their breath for 30 to 90 seconds. With training, many reach 3 to 5 minutes on land.",
                   "The secret isn't bigger lungs. It's relaxing deeply, getting used to the urge to breathe, and letting your body save oxygen.",
                   "Every lesson here is short. Breathing exercises build calm, tables build tolerance, and tests show your progress."],
            symbol: "sparkles"),
        Tip(id: "urge", category: .basics, title: "The urge to breathe",
            summary: "That burning feeling is CO₂, not a lack of oxygen.",
            body: ["As you hold, CO₂ builds up in your blood. Your brain notices and sends a strong 'breathe now!' signal.",
                   "When you first feel it, you still have plenty of oxygen. Training teaches your body to stay calm with more CO₂ around.",
                   "That's what CO₂ tables are for."],
            symbol: "flame.fill"),
        Tip(id: "diaphragm", category: .basics, title: "Breathe with your belly",
            summary: "Your diaphragm is your main breathing muscle. Use it.",
            body: ["Put one hand on your belly and one on your chest. Breathe in so the belly hand rises first, then the ribs widen, then the chest lifts a little.",
                   "Breathe out in reverse: chest, ribs, then belly gently draws in.",
                   "Belly breathing is slower and calmer, and it fills the bottom of your lungs, where most of the air goes."],
            symbol: "lungs.fill"),
        Tip(id: "relaxation", category: .basics, title: "Relaxation is everything",
            summary: "Tense muscles burn oxygen. Calm ones save it.",
            body: ["A clenched jaw, raised shoulders or a busy mind all use oxygen and shorten your hold.",
                   "Long exhales switch on your 'rest and digest' system. Your heart slows and your body gets thrifty.",
                   "If you only take one thing from this app: breathe out slowly before every hold."],
            symbol: "leaf.fill"),
        Tip(id: "final-breath", category: .basics, title: "The final breath",
            summary: "Slow and full, not forced.",
            body: ["Your last breath before a hold should fill you up about 90%: belly, ribs, chest, in one smooth movement over about five seconds.",
                   "Don't cram in extra air. Overfilling makes you tense and uncomfortable, which costs more than the extra air gives.",
                   "Then close your throat gently and relax everything else."],
            symbol: "arrow.up.circle.fill"),
        Tip(id: "recovery", category: .basics, title: "Recovery breathing",
            summary: "The first breaths after a hold matter most.",
            body: ["After a hold, take a quick full breath in, hold it for a second or two with gentle pressure, then let it out passively. Repeat three times.",
                   "These 'hook' breaths raise the pressure in your lungs and help oxygen get back into your blood faster.",
                   "Don't exhale hard and gasp. Never skip recovery breaths."],
            symbol: "arrow.counterclockwise"),

        // Technique
        Tip(id: "box", category: .technique, title: "Box breathing",
            summary: "In, hold, out, hold. Four equal sides.",
            body: ["Used by divers, athletes and soldiers to calm down fast.",
                   "Start with 4 seconds per side. When it feels easy, try 5 or 6. Keep the corners smooth: no gasping, no jerks."],
            symbol: "square.dashed"),
        Tip(id: "478", category: .technique, title: "4-7-8 breathing",
            summary: "A long hold and an even longer exhale. Great before sleep.",
            body: ["In through the nose for 4, hold for 7, out through the mouth for 8 with a soft whoosh.",
                   "It's a gentle way to practise small breath holds while getting very relaxed."],
            symbol: "moon.zzz.fill"),
        Tip(id: "coherent", category: .technique, title: "Coherent breathing",
            summary: "Five and a half breaths a minute.",
            body: ["Breathe in for about 5.5 seconds and out for 5.5, with no pauses. At this rhythm many people's heart rate settles into a smooth wave.",
                   "A few minutes of it is a great warm-up before tables."],
            symbol: "waveform.path"),
        Tip(id: "body-scan", category: .technique, title: "Body scan during holds",
            summary: "Give your mind a job.",
            body: ["During a hold, slowly move your attention from your toes to the top of your head and let each part go heavy.",
                   "Look especially at your jaw, tongue, shoulders, hands and forehead. They tense up without you noticing.",
                   "When you reach the top, start again."],
            symbol: "figure.mind.and.body"),
        Tip(id: "contractions", category: .technique, title: "Contractions",
            summary: "Your belly starts to twitch. That's normal.",
            body: ["Later in a hold your diaphragm begins to spasm: little jerks in your belly or throat. These are 'contractions'.",
                   "They feel alarming at first but they aren't a sign you're out of oxygen. They come from CO₂.",
                   "Beginners should stop around the first contractions. With experience you can relax into them: let them come and go like waves."],
            symbol: "waveform.path.ecg"),
        Tip(id: "distraction", category: .technique, title: "Mind games",
            summary: "Boredom is the enemy of long holds.",
            body: ["Try walking through your home in your head, room by room. Or plan a route you know well, or recall a favourite song from start to finish.",
                   "Don't watch the timer the whole time. Close your eyes and let the app's haptics tell you how it's going."],
            symbol: "brain.head.profile"),
        Tip(id: "no-food", category: .technique, title: "Empty stomach, calm day",
            summary: "Digestion uses oxygen.",
            body: ["Train at least two hours after a big meal. Mornings before breakfast work well for many people.",
                   "Skip caffeine right before a session: it raises your heart rate. Stay hydrated."],
            symbol: "fork.knife"),

        // Science
        Tip(id: "dive-reflex", category: .science, title: "The mammalian dive reflex",
            summary: "Your body has a built-in diving mode.",
            body: ["When your face gets cold and wet and you hold your breath, your heart slows down, often by 10 to 25%.",
                   "Blood moves away from your arms and legs towards your heart and brain, so the most important organs get the oxygen.",
                   "Seals and whales have a super-charged version. A cool damp cloth on your face before a dry hold can give you a taste of it."],
            symbol: "heart.fill"),
        Tip(id: "spleen", category: .science, title: "The spleen trick",
            summary: "Why the third hold feels easier than the first.",
            body: ["During holds your spleen squeezes and releases extra red blood cells into your blood. More red cells means more oxygen carried.",
                   "It takes a few holds to kick in, which is why tables start easy and why your best holds often come after a warm-up."],
            symbol: "drop.fill"),
        Tip(id: "co2-vs-o2", category: .science, title: "CO₂ tables vs O₂ tables",
            summary: "Two different kinds of hard.",
            body: ["CO₂ table: same hold each round, rests get shorter. CO₂ never fully clears, so the urge to breathe gets stronger. It trains comfort with that urge.",
                   "O₂ table: same rest each round, holds get longer. It trains your body to cope with lower oxygen.",
                   "Do one or the other on a day, not both."],
            symbol: "tablecells.fill"),
        Tip(id: "records", category: .science, title: "How far can humans go?",
            summary: "The static apnea world record is over 11 minutes.",
            body: ["Elite freedivers hold their breath lying face down in a pool for more than 11 minutes, with safety divers right next to them.",
                   "Getting from 1 minute to 3 is mostly relaxation and practice. Beyond that it's years of training."],
            symbol: "trophy.fill"),

        // Training
        Tip(id: "one-table", category: .training, title: "One table a day",
            summary: "Rest is part of training.",
            body: ["Do at most one CO₂ or O₂ table per day. Alternate between them across the week.",
                   "Take at least one or two easy days a week with only breathing exercises.",
                   "Deep will warn you if you try to pile hard sessions on top of each other."],
            symbol: "calendar.badge.clock"),
        Tip(id: "pb-tests", category: .training, title: "Test your best, sometimes",
            summary: "Max attempts are hard on the body. Space them out.",
            body: ["Do a personal-best attempt at most once a day, and ideally only a couple of times a week.",
                   "Your tables are built from your PB, so retesting every week or two keeps them right for you.",
                   "Bad day? Your PB doesn't go down. Just try again another time."],
            symbol: "flag.checkered"),
        Tip(id: "plateaus", category: .training, title: "Plateaus are normal",
            summary: "Progress comes in jumps.",
            body: ["Most people improve fast in the first weeks, then hit a wall. That's normal.",
                   "Sleep, stress, food and time of day all change your hold by 20% or more. Compare weeks, not days."],
            symbol: "chart.line.uptrend.xyaxis"),
        Tip(id: "consistency", category: .training, title: "Little and often",
            summary: "Ten minutes a day beats an hour on Sunday.",
            body: ["Short daily sessions build the habit and the adaptation. Your streak is there to help.",
                   "A great week: two CO₂ tables, two O₂ tables, one PB test, and breathing exercises on the other days."],
            symbol: "flame.fill"),

        // Ocean
        Tip(id: "equalise", category: .ocean, title: "Ears and depth",
            summary: "Going down in water means equalising your ears.",
            body: ["Water pressure rises fast as you descend. Divers equalise by gently pushing air into their ears, never forcing it.",
                   "Equalisation is taught hands-on in a freediving course. It's one of the many reasons to learn with an instructor."],
            symbol: "ear.fill"),
        Tip(id: "animals", category: .ocean, title: "The real champions",
            summary: "The ranks in this app end with the ocean's breath-hold heroes.",
            body: ["Sea otters: about 5 minutes. Dolphins: 8 to 10. Emperor penguins: over 20. Weddell seals: up to 80. Sperm whales: around 90.",
                   "The record holder is Cuvier's beaked whale: one dive was tracked at 3 hours 42 minutes.",
                   "They have huge amounts of myoglobin in their muscles, which stores oxygen right where it's needed."],
            symbol: "fish.fill"),
        Tip(id: "course", category: .ocean, title: "Take a course",
            summary: "The safest way into the water.",
            body: ["A beginner freediving course takes two or three days. You learn breathing, safety, rescue, equalisation and good technique in a pool and open water.",
                   "Your dry training here gives you a great head start."],
            symbol: "graduationcap.fill"),
    ]

    // MARK: Quizzes

    public static let quizzes: [QuizQuestion] = [
        QuizQuestion(id: "urge", prompt: "What makes you feel the urge to breathe?",
                     options: ["Running out of oxygen", "Rising CO₂", "Your lungs getting tired"], answer: 1,
                     explanation: "It's CO₂ building up. You usually still have plenty of oxygen when the urge starts."),
        QuizQuestion(id: "where", prompt: "Where is it safe to do breath-hold training from this app?",
                     options: ["In the bathtub", "Lying on a couch", "In a pool if someone's nearby"], answer: 1,
                     explanation: "Dry land only, sitting or lying down. Water training needs a course and a trained buddy."),
        QuizQuestion(id: "blackout", prompt: "How does a blackout usually feel right before it happens?",
                     options: ["Painful", "Like a strong warning", "Often fine, with no warning"], answer: 2,
                     explanation: "Low oxygen doesn't hurt. That's why blackouts are so dangerous in water."),
        QuizQuestion(id: "hyperventilate", prompt: "Why shouldn't you breathe fast and deep before a hold?",
                     options: ["It removes the CO₂ warning without adding much oxygen", "It makes your lungs smaller", "It's fine, it adds lots of oxygen"], answer: 0,
                     explanation: "Your blood is already nearly full of oxygen. Overbreathing only hides the alarm."),
        QuizQuestion(id: "stop", prompt: "You feel tingling in your lips during a hold. What do you do?",
                     options: ["Push for 10 more seconds", "Stop and breathe", "Breathe out a little and keep going"], answer: 1,
                     explanation: "Tingling, dizziness and tunnel vision are stop signs. Breathe, do recovery breaths, rest."),
        QuizQuestion(id: "buddy", prompt: "What is 'one up, one down'?",
                     options: ["A breathing pattern", "One diver goes down while the buddy watches from above", "Hold one minute, rest one minute"], answer: 1,
                     explanation: "Never dive at the same time as your buddy. One of you is always watching."),
        QuizQuestion(id: "watch", prompt: "When do most freediving blackouts happen?",
                     options: ["At the deepest point", "Near or just after the surface", "At the very start"], answer: 1,
                     explanation: "Most happen in the last metres or seconds after surfacing. Buddies watch for 30 seconds after you come up."),
        QuizQuestion(id: "medical", prompt: "Who should check with a doctor before breath-hold training?",
                     options: ["Only professional athletes", "People with heart conditions, epilepsy or pregnancy", "Nobody"], answer: 1,
                     explanation: "If you have a heart, lung or seizure condition, are pregnant or faint easily, ask a doctor first."),
        QuizQuestion(id: "belly", prompt: "When you breathe in properly, what should move first?",
                     options: ["Your shoulders", "Your chest", "Your belly"], answer: 2,
                     explanation: "Belly, then ribs, then chest. Shoulders stay relaxed."),
        QuizQuestion(id: "relax", prompt: "Which part of a breath calms you down the most?",
                     options: ["A long, slow exhale", "A fast inhale", "Holding it in hard"], answer: 0,
                     explanation: "Long exhales slow your heart. That's why the long exhale exercise breathes out twice as long as in."),
        QuizQuestion(id: "final", prompt: "How full should your final breath be?",
                     options: ["As full as physically possible", "About 90%, slow and smooth", "Half full"], answer: 1,
                     explanation: "Full but not forced. Cramming in air makes you tense."),
        QuizQuestion(id: "recovery", prompt: "What are recovery breaths?",
                     options: ["Quick breath in, short squeeze, passive exhale", "Big fast panting", "Breathing out as hard as you can"], answer: 0,
                     explanation: "Three 'hook' breaths help oxygen back into your blood quickly."),
        QuizQuestion(id: "box", prompt: "Box breathing 4-4-4-4 means…",
                     options: ["4 breaths a minute", "In 4, hold 4, out 4, hold 4", "Hold for 4 minutes"], answer: 1,
                     explanation: "Four equal sides of a box, in seconds."),
        QuizQuestion(id: "co2table", prompt: "In a CO₂ table, what changes each round?",
                     options: ["The holds get longer", "The rests get shorter", "Nothing"], answer: 1,
                     explanation: "Holds stay the same, rests shrink, and CO₂ builds up."),
        QuizQuestion(id: "o2table", prompt: "In an O₂ table, what changes each round?",
                     options: ["The holds get longer", "The rests get shorter", "You breathe faster"], answer: 0,
                     explanation: "Rests stay at 2 minutes and the holds grow towards 80% of your best."),
        QuizQuestion(id: "tables-day", prompt: "How many tables should you do in one day?",
                     options: ["As many as possible", "At most one", "One CO₂ and one O₂"], answer: 1,
                     explanation: "One table a day, alternating CO₂ and O₂ across the week."),
        QuizQuestion(id: "contractions", prompt: "Your belly starts twitching late in a hold. These are…",
                     options: ["Contractions from rising CO₂", "A sign you're out of oxygen", "Hiccups"], answer: 0,
                     explanation: "Diaphragm contractions are normal. Beginners stop around the first ones."),
        QuizQuestion(id: "tension", prompt: "Which of these wastes the most oxygen during a hold?",
                     options: ["Lying still", "Clenching your jaw and shoulders", "Closing your eyes"], answer: 1,
                     explanation: "Tense muscles burn oxygen. Scan your body and let go."),
        QuizQuestion(id: "reflex", prompt: "What does the dive reflex do to your heart?",
                     options: ["Speeds it up", "Slows it down", "Nothing"], answer: 1,
                     explanation: "A cold wet face and a breath hold slow your heart to save oxygen."),
        QuizQuestion(id: "spleen", prompt: "Why does your third hold often feel easier than your first?",
                     options: ["Your spleen releases extra red blood cells", "Your lungs grow", "You're just bored"], answer: 0,
                     explanation: "The spleen squeezes out oxygen-carrying red blood cells after a few holds."),
        QuizQuestion(id: "meal", prompt: "When is a good time for a session?",
                     options: ["Right after a big dinner", "Two or more hours after eating", "Straight after an espresso"], answer: 1,
                     explanation: "Digestion and caffeine both raise oxygen use and heart rate."),
        QuizQuestion(id: "pb", prompt: "How often should you do a personal-best attempt?",
                     options: ["Every lesson", "At most once a day, a few times a week", "Never"], answer: 1,
                     explanation: "Max attempts are hard on you. Space them out."),
        QuizQuestion(id: "animal", prompt: "Which animal holds the breath-hold record?",
                     options: ["Sperm whale", "Bottlenose dolphin", "Cuvier's beaked whale"], answer: 2,
                     explanation: "One Cuvier's beaked whale dived for 3 hours 42 minutes."),
        QuizQuestion(id: "record", prompt: "Roughly how long is the human static apnea record?",
                     options: ["About 4 minutes", "Over 11 minutes", "About 30 minutes"], answer: 1,
                     explanation: "Elite freedivers have held for over 11 minutes, with safety divers beside them."),
        QuizQuestion(id: "plateau", prompt: "Your hold was shorter today than yesterday. What does it mean?",
                     options: ["You're getting worse", "Normal day-to-day variation", "Train twice as hard"], answer: 1,
                     explanation: "Sleep, stress and food swing your hold a lot. Look at the trend over weeks."),
        QuizQuestion(id: "water-next", prompt: "You want to try breath holds in the sea. What's the best first step?",
                     options: ["Go alone at a quiet beach", "Take a freediving course", "Use a snorkel and hold longer"], answer: 1,
                     explanation: "A course teaches rescue, buddy skills and equalisation. Never freedive alone."),
    ]
}
