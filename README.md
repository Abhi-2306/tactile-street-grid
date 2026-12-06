# Tactile Street Grid

A SwiftUI iOS app that shows a small street map you can explore by touch without looking at the
screen. Dragging one finger over a street gives a haptic pulse and speaks the street's name once.
Intersections give a stronger, double haptic and speak both names. Apple frameworks only
(SwiftUI, UIKit haptics, AVFoundation speech, XCTest).

**Verification status:** everything below was built and unit tested **only in the iOS Simulator on
GitHub Actions** (macOS runner). It has **not** been run on a physical iPhone. See
[8. Testing on a Device](#8-testing-on-a-device).

## Project layout

```
TactileGrid.xcodeproj          Xcode project (open this in Xcode 16 or later)
TactileGrid/
  App/TactileGridApp.swift     @main entry point
  Model/StreetMap.swift        streets, intersections, hit testing (pure geometry)
  Model/PhysicalScale.swift    millimetres -> points per iPhone model
  Feedback/AnnouncementPolicy.swift   pure "what to play now" decision logic
  Feedback/FeedbackCoordinator.swift  applies decisions to speech + haptics
  Feedback/FeedbackEngines.swift      AVSpeechSynthesizer and UIImpactFeedbackGenerator wrappers
  Views/                       ContentView, StreetMapView, SettingsView
TactileGridTests/              XCTest unit tests
.github/workflows/ios.yml      CI: build, test on an iPhone simulator, take a screenshot
scripts/pick_simulator.py      CI helper that picks an available iPhone simulator
Media/                         screenshot taken by CI
```

Run: open `TactileGrid.xcodeproj`, pick an iPhone simulator or device, press Run. Tests: Cmd-U.
On a real device you need to choose your own signing team in the target's Signing settings.

---

## 1. Summary

The app fills most of the screen with a map of four horizontal streets (Oak, Maple, Pine, Elm)
and three vertical avenues (1st, 2nd, 3rd), giving twelve intersections. A user drags one finger
across it:

| Finger is on | Haptic | Speech |
|---|---|---|
| a street it just entered | one light pulse | street name, once |
| the same street, still moving | none | none |
| an intersection | two heavy pulses, 90 ms apart | "Oak Street and 2nd Avenue" |
| back on a street it was already on via an intersection | none | none |
| no street | none | any speech is cut off |

Speech never queues. Each new announcement stops the previous one first, so after a fast swipe
across several streets only the street under the finger is heard. A Settings screen has a toggle
that turns speech off and keeps haptics.

![App in the iOS Simulator, Oak Street and 2nd Avenue highlighted](Media/screenshot.png)

Screenshot: taken automatically by the CI job in the iOS Simulator (iPhone 16 simulator, Xcode 16.4,
GitHub Actions `macos-15` runner). The app was
launched with `-screenshotDemo`, which highlights one intersection without playing feedback, because
a CI screenshot cannot include a finger.

## 2. Focus Areas

- **Feedback timing correctness.** The core requirement is "speak once, never pile up". I kept
  the decision logic (`AnnouncementPolicy`) as a pure value type with no timers or audio, so the
  rules are explicit and unit tested, and the coordinator only applies them.
- **Physical street width.** Following a street with a fingertip depends on millimetres, not
  points. Streets are 9 mm wide on every iPhone (details in section 4).
- **Hit testing that matches the drawing.** One model (`StreetMap`) computes both the rectangles
  that are drawn and the hit test, so what you see is what you touch.
- **VoiceOver.** The map is a direct-interaction element; every other control is a standard
  SwiftUI control with a label and a large hit area.

## 3. Time Allocation

About 4 hours in total.

| Activity | Time |
|---|---|
| Reading the assignment, working out what to build and how to approach it with Claude, and planning | ~1–1.5 hrs |
| Claude Code building the project, setting up CI, and fixing until the build was green | ~1.5–2 hrs |
| Reviewing the code, the CI results, and the README | ~1 hr |

## 4. Decisions & Trade-offs

- **Street width: 9 mm.** An adult index fingertip's contact patch is roughly 8 to 10 mm wide,
  so 9 mm can be followed by touch and still leaves wide gaps between streets on the smallest
  supported phone. 9 mm is about 54 to 59 points depending on the device, above Apple's 44-point
  minimum touch target.
- **Same physical size on every iPhone.** iOS points are not a fixed physical size (about 163 pt
  per inch on an iPhone SE, about 153 on most 3x iPhones, about 165 on the minis), and iOS has no
  public API for pixel density. `PhysicalScale` reads the hardware model identifier
  (`utsname.machine`, or `SIMULATOR_MODEL_IDENTIFIER` in the Simulator), looks up points per
  inch (pixels per inch / native scale) for models that differ from the norm, and otherwise falls
  back to 460/3 for 3x screens and 326/2 for 2x screens. Width in points = mm / 25.4 x points per
  inch. Trade-off: a future iPhone with an unusual density would need a table entry; the fallback
  is within about 2 percent for current models.
- **Interrupt instead of queue.** `AVSpeechSynthesizer` queues utterances by default, which is
  exactly what makes names play late. Every announcement calls `stopSpeaking(at: .immediate)`
  first, and leaving all streets also stops speech. Trade-off: on a very fast swipe a name may be
  cut after a syllable. I preferred that over a settle delay, which would make every announcement
  late.
- **Intersection exit is silent.** Sliding along Oak Street through an intersection announces
  "Oak Street and 1st Avenue" but does not repeat "Oak Street" afterwards, because the finger
  never left Oak Street. This avoids chatter when tracing a long street.
- **Hysteresis.** Once on a street, the finger must move 4 pt beyond its edge to leave it, so a
  finger resting on an edge does not flicker on and off and re-announce.
- **Distinct haptics.** Street: one light `UIImpactFeedbackGenerator` impact at 0.7 intensity.
  Intersection: two heavy impacts at full intensity 90 ms apart, which differs in both strength
  and rhythm. Core Haptics would allow custom patterns but adds complexity that wasn't needed here.
- **Speech engine: AVSpeechSynthesizer, also under VoiceOver.** VoiceOver announcements
  (`UIAccessibility.post(.announcement)`) cannot be reliably cancelled, so they would break the
  no-pile-up rule. The utterance uses `prefersAssistiveTechnologySettings` to follow the user's
  VoiceOver voice and rate. The audio session is `.playback` so speech plays with the silent switch
  on.
- **VoiceOver exploration.** The map view is a single accessibility element with the
  `.allowsDirectInteraction` trait, so with VoiceOver on, touches go straight to the drag
  gesture. Its label is "Street map", its value is the current location, and its hint explains how
  to use it. The on-screen location text is hidden from VoiceOver to avoid duplicate speech.
  Settings and Done are standard SwiftUI controls with 44 to 56 pt minimum heights.
- **Testability.** Speech and haptics sit behind small protocols (`SpeechEngine`,
  `HapticEngine`). The tests use a mock speech engine that behaves like `AVSpeechSynthesizer`'s
  queue: speak appends, stop clears.
- **Hand-written Xcode project.** The project was authored without a Mac and uses Xcode 16
  folder-synchronised groups, so new Swift files dropped into `TactileGrid/` are picked up
  without editing the project file.

### Unit tests (all pass in CI)

- `HitTestingTests`: a point returns the right street (horizontal and vertical), intersection
  (with "Oak Street and 2nd Avenue" as its spoken text), or nothing (between streets and outside
  the map). It also checks the street edge boundary and hysteresis.
- `SpeechDecisionTests`: a name is not repeated while the finger stays on one street; after a fast
  swipe only the latest street is left in the speech queue; going off every street stops speech
  with no haptic; an intersection uses the stronger haptic and both names; speech off keeps
  haptics; lifting and touching the same street again announces it again.
- `PhysicalScaleTests`: the street works out to 9 mm on several iPhone models with different
  densities, and is at least 44 pt.

## 5. Least Complete Area

- **Nothing has been tried on a real iPhone or with VoiceOver**, so haptic strength, speech
  latency and the direct-interaction behaviour are unverified (section 8).
- The points-per-inch table covers older outliers (minis, Plus, X/XS/11 Pro) but would need
  entries for any future device whose density differs from the fallback.
- With more time: Core Haptics patterns per street type, an audio "edge" cue when the finger drifts
  toward a street's border, a research log (see section 6), more varied maps loaded from JSON, and
  UI tests that drive the drag gesture.

## 6. Research Relevance

Because hit testing, feedback decisions and output are separate pieces, each can be varied
independently as a study condition: haptic-only, speech-only, or both, using the existing speech
toggle and the `HapticEngine` protocol. Every finger update already passes through
`FeedbackCoordinator`, so logging time-stamped touch points with their hit result would record
full exploration traces, such as how users follow streets, how often they lose a street, and how
long they take to find a named intersection. Map layouts are data, so the same participant could
explore different grids and then be asked to reconstruct them, which measures mental-map accuracy.
Because street width is fixed in millimetres, results are comparable across iPhone models,
which matters when participants use their own devices.

## 7. Use of AI Tools

- **Tools and what each was used for:**
  - **Claude (claude.ai):** helped me plan the approach and work out how to build and verify an iOS app without a Mac (using GitHub Actions), and helped me write the prompt for Claude Code.
  - **Claude Code:** built the Xcode project, Swift source, unit tests and README from the assignment PDF. It also set up the GitHub repo and the GitHub Actions workflow, ran CI until it was green, and captured the simulator screenshot.
  - My role was planning, directing the tools, and reviewing the code and results.

- **Prompts actually used (copied as written):**

  1. The prompt I gave Claude Code:

     > hi claude, attached a pdf of a take-home technical assessment for an iOS RA role. i'm on windows and dont have a mac so i can't run xcode. follow the instructions in the pdf and complete it, only apple frameworks. push it to a public github repo and set up github actions on a mac runner to build it and run the tests on an iphone simulator, keep fixing till it's green and take a screenshot of the app. in the readme only say what actually got tested (simulator via github actions, not on a real iphone) and leave the hours and my prompts sections for me. give me a zip at the end. deadline is 5pm ET today so stop by 4:15 and give me whatever's done

  2. My Claude Code setup has a prompt-refiner hook, which expanded the prompt above into this structured task spec before work started:

     > Goal: Complete the iOS RA take-home in "R135643 - Technical Round (1).pdf" from scratch, get it building and passing tests in CI, and hand back a zip, all before 4:15 PM ET today.
     >
     > Where:
     > - Working folder: D:\Tact (new; I'll create it)
     > - Spec: copy c:\Users\P. Abhijith\Downloads\TactileGrid\Tact\R135643 - Technical Round (1).pdf into D:\Tact, outside the repo, so the PDF is not committed
     > - Env: Windows with no Mac or Xcode, so everything is built and run on GitHub Actions macOS runners.
     >
     > Constraints:
     > - Start from scratch.
     > - All work happens on D: (repo, build outputs, screenshot, zip).
     > - Use Apple frameworks only.
     > - Push to a new public GitHub repo.
     > - CI must run on a macOS runner: build, then run the tests on an iPhone simulator. Keep fixing until it is green.
     > - Take a screenshot of the app running in the CI simulator.
     > - The README states only what was actually verified: iOS Simulator via GitHub Actions, not a real iPhone.
     > - The README keeps the "Hours" and "My prompts" sections empty for the user to fill in.
     > - Stop at 4:15 PM ET and hand over whatever is done.
     >
     > Done when:
     > - Every PDF requirement is met.
     > - The latest CI run is green, with the tests passing on the simulator.
     > - The screenshot is in the repo.
     > - The README is accurate.
     > - A zip of the final repo is on D:.
     >
     > Out of scope: real-device testing, filling in hours or prompts, the old TactileGrid project.
     >
     > Suggested route: read the PDF, write the Xcode project and tests by hand, add the workflow, then push and iterate on CI.

- **A case where an AI answer was wrong:** I didn't find a confirmed failure. CI went green on the first try, and all unit tests passed on the iOS Simulator. But I haven't used the app myself in Xcode, the Simulator, or on an iPhone, so problems in the parts the tests don't cover could still be there: haptic feel, speech timing on hardware, and VoiceOver drag.

- **A part I can change without AI:** `AnnouncementPolicy.decide` (Feedback/AnnouncementPolicy.swift).
  It remembers the last hit result. If the new result is the same, nothing happens; that rule is
  what stops repeated speech while staying on one street. If the new result is "no street", it
  returns `.silence`, which stops speech. Otherwise it announces, except when the finger slides
  from an intersection back onto one of that intersection's streets. To change behaviour (for
  example, to re-announce the street after an intersection), I would edit that one `if` statement
  and the matching test.

## 8. Testing on a Device

I did not have a physical iPhone (or a Mac). What was verified:

- The project builds with Xcode on a GitHub Actions macOS runner, and all unit tests pass in the
  iOS Simulator (iPhone 16 simulator, Xcode 16.4, GitHub Actions `macos-15` runner): 19 tests,
  0 failures.
- The app launches in the Simulator and renders the map (the screenshot above).

What I could **not** verify:

- Haptics: the Simulator has no Taptic Engine, so the street versus intersection pulses have not
  been felt.
- Real speech output and timing. The interruption logic is unit tested against a mock, not heard
  on hardware.
- Dragging with a real finger, including whether 9 mm feels right and whether the 4 pt hysteresis
  is enough.
- VoiceOver on: the direct-interaction map, and VoiceOver focus and labels on Settings, the toggle
  and Done. VoiceOver was not run at all.
- That the street is physically 9 mm wide on a real screen. That relies on the points-per-inch
  table, which was unit tested but not measured with a ruler.
- Behaviour with the silent switch on, and alongside other audio.
