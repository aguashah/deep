import XCTest
@testable import DeepCore

final class TablesTests: XCTestCase {
    func testCO2TableHoldsConstantRestsShrink() {
        let s = Tables.co2(pb: 120, rounds: 8)
        let holds = s.phases.filter { $0.kind == .hold }
        let rests = s.phases.filter { $0.kind == .breathe }
        XCTAssertEqual(holds.count, 8)
        XCTAssertTrue(holds.allSatisfy { $0.duration == 60 })
        XCTAssertEqual(rests.first?.duration, 120)
        XCTAssertEqual(rests.last?.duration, 15)
        XCTAssertEqual(rests.map(\.duration), rests.map(\.duration).sorted(by: >))
        XCTAssertEqual(s.roundCount, 8)
    }

    func testO2TableRestsConstantHoldsGrowCappedAt80Percent() {
        let s = Tables.o2(pb: 100, rounds: 8, toFraction: 0.95)
        let holds = s.phases.filter { $0.kind == .hold }.map(\.duration)
        XCTAssertEqual(holds.first, 40)
        XCTAssertEqual(holds.last, 80, "never above 80% of PB")
        XCTAssertEqual(holds, holds.sorted())
        XCTAssertTrue(s.phases.filter { $0.kind == .breathe }.allSatisfy { $0.duration == 120 })
    }

    func testTinyAndHugePBAreClamped() {
        XCTAssertGreaterThanOrEqual(Tables.co2(pb: 3).phases.filter { $0.kind == .hold }.first!.duration, 15)
        XCTAssertLessThanOrEqual(Tables.o2(pb: 5000).phases.filter { $0.kind == .hold }.last!.duration, 480)
    }

    func testStaticHoldIsOpenEndedWithTarget() {
        let e = ExerciseFactory.make(.hold(50), pb: 90)
        let hold = e.session!.phases.first { $0.kind == .hold }!
        XCTAssertTrue(hold.isOpenEnded)
        XCTAssertEqual(hold.target, 45)
        // Prep ends on a final breath right before the hold.
        let i = e.session!.phases.firstIndex { $0.kind == .hold }!
        XCTAssertEqual(e.session!.phases[i - 1].label, "Final breath")
    }

    func testBreathPatternSkipsZeroSteps() {
        let s = BreathPattern(4, 0, 8, 0, cycles: 3).session()
        XCTAssertEqual(s.phases.count, 6)
        XCTAssertEqual(s.cycleCount, 3)
        XCTAssertEqual(BreathPattern.box[0].name, "4-4-4-4")
        XCTAssertEqual(BreathPattern.coherent[0].name, "5.5-5.5")
    }
}

final class ScoringTests: XCTestCase {
    func testStaticHoldScore() {
        let r = SessionResult(phasesDone: 10, phasesTotal: 10, holds: [.init(planned: nil, target: 60, held: 45, completed: true)], finished: true)
        XCTAssertEqual(Scoring.score(kind: .staticHold, result: r, pb: 120, plannedHolds: 1), 75)
    }

    func testTableScoreCountsMissingRounds() {
        let full = HoldOutcome(planned: 30, target: nil, held: 30, completed: true)
        let half = HoldOutcome(planned: 30, target: nil, held: 15, completed: false)
        let r = SessionResult(phasesDone: 8, phasesTotal: 20, holds: [full, full, full, half], finished: false)
        XCTAssertEqual(Scoring.score(kind: .co2Table, result: r, pb: 60, plannedHolds: 8), 44)
    }

    func testMaxHoldNinetyPercentIsFull() {
        let r = SessionResult(phasesDone: 1, phasesTotal: 1, holds: [.init(planned: nil, target: 100, held: 90, completed: true)], finished: true)
        XCTAssertEqual(Scoring.score(kind: .maxHold, result: r, pb: 100, plannedHolds: 1), 100)
    }

    func testOnlyOpenHoldsCanSetPB() {
        let r = SessionResult(phasesDone: 1, phasesTotal: 1, holds: [.init(planned: 90, target: nil, held: 90, completed: true),
                                                                      .init(planned: nil, target: 60, held: 70, completed: true)], finished: true)
        XCTAssertEqual(r.longestOpenHold, 70)
    }

    func testXP() {
        XCTAssertEqual(Scoring.xp(forLessonScore: 100, passed: true), 15)
        XCTAssertEqual(Scoring.xp(forLessonScore: 60, passed: true), 10)
        XCTAssertEqual(Scoring.xp(forLessonScore: 30, passed: false), 2)
    }

    func testFormat() {
        XCTAssertEqual(Format.mmss(75), "1:15")
        XCTAssertEqual(Format.mmss(9.9), "0:09")
        XCTAssertEqual(Format.long(120), "2 min")
    }
}

final class RankTests: XCTestCase {
    func testTiersAscendAndEndWithAnimals() {
        XCTAssertEqual(Rank.forXP(0).tier, .landLubber)
        XCTAssertEqual(Rank.forXP(0).title, "Land Lubber I")
        XCTAssertEqual(Rank.forXP(3000).tier, .beakedWhale)
        XCTAssertNil(Rank.forXP(99_999).xpToNext)
        let mins = Tier.allCases.map(\.minXP)
        XCTAssertEqual(mins, mins.sorted())
        XCTAssertTrue(Tier.allCases.suffix(6).allSatisfy(\.isAnimal))
        XCTAssertFalse(Tier.freediver.isAnimal)
    }

    func testDivisions() {
        XCTAssertEqual(Rank.forXP(Tier.paddler.divisionXP(2)).division, 2)
        XCTAssertEqual(Rank.forXP(Tier.paddler.divisionXP(3)).division, 3)
    }
}

final class CurriculumTests: XCTestCase {
    func testIDsUniqueAndContentExists() {
        let ids = Curriculum.allLessons.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count)
        for l in Curriculum.allLessons {
            XCTAssertFalse(l.items.isEmpty, l.id)
            for item in l.items {
                if item.kind == .card { XCTAssertNotNil(Content.tip(item.key), "\(l.id) card \(item.key)") }
                if item.kind == .quiz { XCTAssertNotNil(Content.quiz(item.key), "\(l.id) quiz \(item.key)") }
            }
        }
    }

    func testQuizAnswersInRange() {
        for q in Content.quizzes { XCTAssertTrue(q.options.indices.contains(q.answer), q.id) }
        XCTAssertEqual(Content.quizzes.map(\.id).count, Set(Content.quizzes.map(\.id)).count)
        XCTAssertEqual(Content.tips.map(\.id).count, Set(Content.tips.map(\.id)).count)
    }

    /// Never ask something before teaching it: each quiz's tip card comes earlier in the same lesson.
    /// Checkpoints and review lessons may instead rely on a card from an earlier lesson.
    func testEveryQuizIsTaughtFirst() {
        var taughtEarlier: Set<String> = []
        for l in Curriculum.allLessons {
            var taughtHere: Set<String> = []
            for item in l.items {
                if item.kind == .card { taughtHere.insert(item.key) }
                if item.kind == .quiz, let q = Content.quiz(item.key) {
                    XCTAssertNotNil(Content.tip(q.tip), "quiz \(q.id) points to missing tip \(q.tip)")
                    let ok = taughtHere.contains(q.tip)
                        || ((l.isCheckpoint || Curriculum.reviewLessons.contains(l.id)) && taughtEarlier.contains(q.tip))
                    XCTAssertTrue(ok, "\(l.id): quiz '\(q.id)' comes before its card '\(q.tip)'")
                }
            }
            taughtEarlier.formUnion(taughtHere)
        }
    }

    func testTheoryUnitsAreReadingOnly() {
        for title in ["Mind Over Matter", "Water Safety", "Ocean Smarts"] {
            let u = Curriculum.units.first { $0.title == title }!
            XCTAssertTrue(u.lessons.allSatisfy(\.isTheory), title)
        }
        XCTAssertEqual(Curriculum.units.map(\.id), Array(1...Curriculum.units.count))
    }

    func testAtMostOneTablePerLesson() {
        for l in Curriculum.allLessons {
            XCTAssertLessThanOrEqual(l.items.filter { $0.kind == .co2Table || $0.kind == .o2Table || $0.kind == .maxHold }.count, 1, l.id)
        }
    }

    func testSequentialUnlock() {
        let first = Curriculum.allLessons[0].id, second = Curriculum.allLessons[1].id
        XCTAssertTrue(Curriculum.isUnlocked(first, passed: []))
        XCTAssertFalse(Curriculum.isUnlocked(second, passed: []))
        XCTAssertTrue(Curriculum.isUnlocked(second, passed: [first]))
    }

    func testSafetyComesBeforeAnyTable() {
        let firstTable = Curriculum.allLessons.firstIndex { $0.intensity >= .moderate }!
        let safety = Curriculum.allLessons.firstIndex { $0.id == "u2l6" }!
        XCTAssertLessThan(safety, firstTable)
    }
}

final class TrainingLoadTests: XCTestCase {
    let noon = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: Date())!
    func ago(_ minutes: Double) -> Date { noon.addingTimeInterval(-minutes * 60) }

    func testFreshDayNoWarning() {
        XCTAssertNil(TrainingLoad.warningBeforeStarting(.hard, events: [], now: noon))
        XCTAssertEqual(TrainingLoad.status([], now: noon), .fresh)
    }

    func testSecondTableCautionsThirdStops() {
        let one = [LoadEvent(date: ago(60), intensity: .hard, isLesson: true)]
        XCTAssertEqual(TrainingLoad.warningBeforeStarting(.hard, events: one, now: noon)?.level, .caution)
        XCTAssertNil(TrainingLoad.warningBeforeStarting(.light, events: one, now: noon))
        let two = one + [LoadEvent(date: ago(30), intensity: .hard, isLesson: false)]
        XCTAssertEqual(TrainingLoad.warningBeforeStarting(.hard, events: two, now: noon)?.level, .stop)
        XCTAssertEqual(TrainingLoad.status(two, now: noon), .done)
    }

    func testMaxAttemptOncePer20Hours() {
        let yesterdayEvening = noon.addingTimeInterval(-15 * 3600)
        let e = [LoadEvent(date: yesterdayEvening, intensity: .max, isLesson: false)]
        XCTAssertEqual(TrainingLoad.warningBeforeStarting(.max, events: e, now: noon)?.title, "One max attempt a day")
        let old = [LoadEvent(date: noon.addingTimeInterval(-26 * 3600), intensity: .max, isLesson: false)]
        XCTAssertNil(TrainingLoad.warningBeforeStarting(.max, events: old, now: noon))
    }

    func testManyLessonsCaution() {
        let e = (0..<8).map { LoadEvent(date: ago(Double($0) * 20 + 5), intensity: .light, isLesson: true) }
        XCTAssertEqual(TrainingLoad.warningBeforeStarting(.light, events: e, now: noon)?.title, "That's a lot of lessons")
    }

    func testBreakNudge() {
        let e = (0..<4).map { LoadEvent(date: ago(Double($0) * 8), intensity: .light, isLesson: true) }
        XCTAssertTrue(TrainingLoad.suggestsBreak(e, now: noon))
        XCTAssertFalse(TrainingLoad.suggestsBreak(Array(e.prefix(3)), now: noon))
    }

    func testYesterdayDoesNotCount() {
        let e = [LoadEvent(date: noon.addingTimeInterval(-30 * 3600), intensity: .hard, isLesson: true)]
        XCTAssertEqual(TrainingLoad.points(e, now: noon), 0)
    }
}

final class AudioTests: XCTestCase {
    func testAmbienceIsAudibleAndNeverClips() {
        var a = LofiMusic()
        var peak: Float = 0, sum: Double = 0, jump: Float = 0, last: Float = 0
        let n = 44_100 * 30
        for _ in 0..<n {
            let (l, r) = a.next()
            peak = max(peak, abs(l), abs(r))
            sum += Double(l * l)
            jump = max(jump, abs(l - last)); last = l
        }
        print("ambience max jump \(jump)")
        // Clicks and crackle show up as sudden jumps between neighbouring samples.
        XCTAssertLessThan(jump, 0.08)
        let rms = sqrt(sum / Double(n))
        print("ambience peak \(peak) rms \(rms)")
        XCTAssertLessThan(peak, 0.9)
        XCTAssertGreaterThan(rms, 0.02)
        XCTAssertLessThan(rms, 0.3)
    }

    func testSynthRendersAndStaysInRange() {
        let s = Synth.render([.init(523.25, at: 0, for: 0.3), .init(659.25, at: 0.1, for: 0.3)])
        XCTAssertEqual(s.count, Int(0.4 * 44_100) + 1)
        XCTAssertTrue(s.allSatisfy { abs($0) <= 1 })
        XCTAssertGreaterThan(s.map { abs($0) }.max()!, 0.1)
        XCTAssertEqual(Array(Synth.wav(s).prefix(4)), Array("RIFF".utf8))
    }

    func testBubblesRingAndDecay() {
        let b = Bubbles.burst(count: 10, over: 1)
        XCTAssertTrue(b.allSatisfy { abs($0) <= 0.91 })
        XCTAssertGreaterThan(b.map { abs($0) }.max()!, 0.1)
        let one = Bubbles.single()
        XCTAssertLessThan(abs(one.last!), 0.001, "a bubble dies away")
    }
}

final class PracticeDeckTests: XCTestCase {
    func testWhatGoesIntoTheDeck() {
        XCTAssertTrue(PracticeDeck.shouldAdd(.quiz("urge"), score: 0))
        XCTAssertFalse(PracticeDeck.shouldAdd(.quiz("urge"), score: 100))
        XCTAssertTrue(PracticeDeck.shouldAdd(.co2(1), score: 40))
        XCTAssertFalse(PracticeDeck.shouldAdd(.hold(50), score: 90))
        XCTAssertFalse(PracticeDeck.shouldAdd(.card("urge"), score: 0))
    }

    func testReviewTeachesBeforeAskingAndLimitsHardSessions() {
        let l = PracticeDeck.review([.quiz("urge"), .co2(2), .o2(2), .quiz("blackout"), .quiz("urge")])!
        // Each quiz has its card before it (once per tip).
        var taught: Set<String> = []
        for item in l.items {
            if item.kind == .card { taught.insert(item.key) }
            if item.kind == .quiz { XCTAssertTrue(taught.contains(Content.quiz(item.key)!.tip), item.key) }
        }
        XCTAssertEqual(l.items.filter { $0.kind == .card && $0.key == "urge" }.count, 1)
        XCTAssertEqual(l.items.filter { $0.intensity >= .hard }.count, 1, "one hard session per review")
        XCTAssertNil(PracticeDeck.review([]))
    }
}
