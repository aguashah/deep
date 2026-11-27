# 🌊 Deep — hold your breath longer

![iOS 18+](https://img.shields.io/badge/iOS-18%2B-1E90FF?style=flat-square&logo=apple&logoColor=white&labelColor=000000) ![SwiftUI](https://img.shields.io/badge/SwiftUI-native-1E90FF?style=flat-square&logo=swift&logoColor=white&labelColor=000000) ![Vibecoded](https://img.shields.io/badge/vibecoded-with%20Claude-ff5ad9?style=flat-square&labelColor=000000)

> 🤖 **Vibecoded.** Built by AI ([Claude](https://claude.ai)) from my prompts. I decide what it does and test it on my iPhone. Treat it as a prototype, not production software.

A native iPhone app that trains your breath hold with short, game-like lessons: calm breathing, CO₂ and O₂ tables, timed holds and the science of diving. Ocean blue on black, chunky buttons, streaks and confetti.

> ⚠️ **Dry land only.** Every exercise is for sitting or lying down out of the water. Breath holding can cause blackouts with no warning. Never train in or near water alone.

## What it does

| | Feature | Details |
|:-:|:--|:--|
| 🛤️ | **Lesson path** | 9 units, 54 lessons, Duolingo style: Surface · Safety First · Calm Mind · Static Basics · CO₂ Tolerance · O₂ Tolerance · Dive Reflex · Train Like a Pro · The Deep. Lessons mix tip cards, quizzes and timed sessions and unlock one by one. |
| 🫁 | **Exercises** | Belly breathing, box breathing, long exhale, 4-7-8, coherent breathing, recovery breaths, static holds, CO₂ tables, O₂ tables, PB attempts. Tables and holds scale to your personal best. |
| 🫧 | **Session screen** | A breathing orb that swells and shrinks with each breath and fills with water while you hold. Haptics and soft chimes so you can train with your eyes closed, 3-2-1 countdown before holds, screen stays awake. |
| 🧘 | **Free practice** | Any exercise any time, with your own settings (box side length, table rounds and hold %, hold goal…). |
| 💡 | **Tips** | 30 short guides across safety, basics, technique, science, training and the ocean. |
| ⚠️ | **Overtraining warnings** | A daily load meter. Warns before a second table, a second max attempt within 20 h, a heavy-load day or a 9th lesson, and nudges a break after 4 lessons in 45 min. Never blocks: you choose. |
| 🏆 | **Ranks** | 12 tiers with 3 divisions each: Land Lubber → Paddler → Surfer → Snorkeler → Diver → Freediver, then the animals: Sea Otter → Dolphin → Emperor Penguin → Weddell Seal → Sperm Whale → Beaked Whale. Each recolours the app, deeper and more bioluminescent as you sink. |
| 📈 | **Me** | Best hold, hold history chart, streak, lessons, total time held, today's load, settings. |
| 👥 | **Profiles** | Everyone on the phone gets their own PB, lessons, XP and streak. |

No account, no backend, no tracking.

## Stack

Same as Voice Finder: Swift 6 toolchain + SwiftUI (iOS 18+, iPhone, dark only), SwiftData, Swift Charts, a local **`DeepCore`** package with all non-UI logic (tables, curriculum, scoring, ranks, training load) unit-tested with `swift test`, and **XcodeGen** (`project.yml`).

```
Deep/                   the app (SwiftUI)
  Design/               colours, chunky buttons, tier badges, breath orb, confetti
  Features/             Onboarding · Path · Session · Practice · Tips · Me · Ranks · Safety · Profiles
  Data/                 SwiftData models, progress store
Packages/DeepCore/      pure logic + tests
```

## Run it

```bash
open Deep.xcodeproj
```

- **On your iPhone:** [docs/RUN_ON_IPHONE.md](docs/RUN_ON_IPHONE.md) (free Apple ID, 7-day signing).
- **Tests:** `cd Packages/DeepCore && swift test`.
- **Regenerate the project** after adding files: `xcodegen generate`.
- **Debug launch arguments:** `-demoData` (`-demoXP 3000` to preview a rank, `-demoLoad` for a busy day), `-inMemory`, `-tabPractice`, `-tabTips`, `-tabMe`, `-openRanks`, `-openLesson u5l2`, `-skipIntro`, `-autoStart`, `-fast` (10× clock). `scripts/sim.sh <args>` builds and launches on the simulator.

## Status

**v0.1, first build, running on my iPhone.** 0 warnings, 24 tests pass.
