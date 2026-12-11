# 🌊 Deep — hold your breath longer

**▶ [See it in action](https://slicingreaper.github.io/deep/)**: screenshots and a tour. Run it yourself with Xcode (below).

![iOS 18+](https://img.shields.io/badge/iOS-18%2B-1E90FF?style=flat-square&logo=apple&logoColor=white&labelColor=000000) ![SwiftUI](https://img.shields.io/badge/SwiftUI-native-1E90FF?style=flat-square&logo=swift&logoColor=white&labelColor=000000) ![Vibecoded](https://img.shields.io/badge/vibecoded-with%20Claude-ff5ad9?style=flat-square&labelColor=000000)

> 🤖 **Vibecoded.** Built by AI ([Claude](https://claude.ai)) from my prompts. I decide what it does and test it on my iPhone. Treat it as a prototype, not production software.

A native iPhone app that trains your breath hold with short, game-like lessons: calm breathing, CO₂ and O₂ tables, timed holds and the science of diving. Ocean blue on black, chunky buttons, streaks and confetti.

<p align="center">
  <img src="docs/screenshots/splash.png" width="230" alt="Launch screen with rising bubbles">
  <img src="docs/screenshots/path.png" width="230" alt="Lesson path">
  <img src="docs/screenshots/breathing.png" width="230" alt="Breathing session">
</p>
<p align="center">
  <img src="docs/screenshots/lesson.png" width="230" alt="Reading card in a theory lesson">
  <img src="docs/screenshots/practice.png" width="230" alt="Free practice and practice deck">
  <img src="docs/screenshots/ranks.png" width="230" alt="Ranks from Land Lubber to Beaked Whale">
</p>

> ⚠️ **Dry land only.** Every exercise is for sitting or lying down out of the water. Breath holding can cause blackouts with no warning. Never train in or near water alone.

## What it does

| | Feature | Details |
|:-:|:--|:--|
| 🛤️ | **Lesson path** | 12 units, 72 lessons, Duolingo style: Surface · Safety First · Calm Mind · **Mind Over Matter** · Static Basics · CO₂ Tolerance · O₂ Tolerance · **Water Safety** · Dive Reflex · Train Like a Pro · **Ocean Smarts** · The Deep. The three bold units are reading and quizzes only. Every lesson goes read → quiz → exercise, and a test makes sure no quiz ever comes before the card that teaches it. Finishing a lesson always moves you on: no scores to beat, no retry gate. |
| 🗂️ | **Practice deck** | Every quiz you miss and every exercise you score under 60 on goes into a deck. Review it from the card on the path or in Practice: get one right and it leaves the deck. Reviews still show each question's card first, and take at most one hard session. |
| 🫁 | **Exercises** | Belly breathing, box breathing, long exhale, 4-7-8, coherent breathing, recovery breaths, static holds, CO₂ tables, O₂ tables, PB attempts. Tables and holds scale to your personal best. |
| 🫧 | **Session screen** | Soft, slowly morphing blobs in one colour (three layers, the outer ones trailing behind the core) that swell and shrink with each breath, with tiny bubbles drifting past while you hold. Nothing written on the orb, just one quiet line beneath it. Haptics and soft chimes so you can train with your eyes closed, 3-2-1 countdown before holds, screen stays awake. |
| 🧘 | **Free practice** | Any exercise any time, with your own settings (box side length, table rounds and hold %, hold goal…). |
| 💡 | **Tips** | 57 short guides across safety, basics, technique, mind, science, training, water safety and the ocean. |
| 🫧 | **Launch** | Bubbles rise out of the dark with realistic bubble sounds (modelled on how real bubbles ring and rise), a blob forms the logo, then it sinks away into the app. |
| ✨ | **Animations** | Content floats up into place one item after another on every screen (path nodes, tiles, tips, cards, quiz answers, results), phase labels crossfade, the orb grows in. Reduce Motion turns it into simple fades. |
| 🎵 | **Music** | Soothing lo-fi with an underwater feel, generated live so it never plays the same way twice and needs no licence: electric-piano chords two bars each, soft bass, a quiet swung beat, bell notes drifting through an echo, a slight tape wobble. It never just stops: full on the home screens, quieter in lessons, and quiet and muffled (like hearing it underwater) during breathing exercises, gliding between levels. |
| 🔊 | **Sound effects** | Game-style sounds for buttons, quiz answers, finished lessons, new records and rank-ups, plus breathing chimes in sessions. Music, effects, chimes and haptics each have a toggle. Plays with the silent switch on and mixes with your own music. |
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
git clone git@github.com:SlicingReaper/deep.git
cd deep
open Deep.xcodeproj
```

Pick an iPhone simulator and press ▶︎.

- **On your iPhone:** [docs/RUN_ON_IPHONE.md](docs/RUN_ON_IPHONE.md) (free Apple ID, 7-day signing).
- **Friends without a Mac/Xcode:** `scripts/make_ipa.sh` builds an unsigned `.ipa`; they install it with AltStore → [docs/INSTALL_FOR_FRIENDS.md](docs/INSTALL_FOR_FRIENDS.md).
- **Tests:** `cd Packages/DeepCore && swift test`.
- **Regenerate the project** after adding files: `xcodegen generate`.
- **Debug launch arguments:** `-noSplash`, `-demoData` (`-demoXP 3000` to preview a rank, `-demoLoad` for a busy day), `-inMemory`, `-tabPractice`, `-tabTips`, `-tabMe`, `-openRanks`, `-openLesson u5l2`, `-skipIntro`, `-autoStart`, `-fast` (10× clock). `scripts/sim.sh <args>` builds and launches on the simulator.

## Status

**v0.5, running on my iPhone.** 0 warnings, 31 tests pass (including one that listens to 30 s of the music and fails on any click or crackle).

- v0.5: practice deck for missed questions and exercises; lessons always move you on, no high scores on the path.
- v0.4: lo-fi music instead of ocean sounds, realistic bubble sounds, music steps down in lessons and sessions instead of stopping, no crackle.
- v0.3: calm blob breathing visual, bubble launch screen, entry animations everywhere, music plays with the silent switch on.
- v0.2: one-colour orb, music and sound effects, 3 reading units (mind, water safety, ocean smarts), quizzes always after their card.
- v0.1: first build.

**Own music:** drop a licensed `.mp3` or `.m4a` into `Deep/Resources/`, run `xcodegen generate` and rebuild, and it loops instead of the generated music. NCS tracks are only free for videos and streams; putting them in an app needs a licence from [ncs.io/licensing](https://ncs.io/licensing).
