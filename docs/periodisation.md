# Chassis — Periodisation Audit

Source of truth: `/Users/ramon/Chassis/Chassis/Model/Programme.swift` (262 lines, read in full),
with `Domain.swift` (`SessionMeta`, `TrainingMax`, `Exercise.isHard`) and `DerivedMetrics.swift`
for how sets are counted. Numbers below were extracted mechanically by replaying the data
structure, not read off by eye. Extraction script: `sci/tab.py` in this scratchpad.

**Headline:** the main-lift prescription is well built and should mostly be left alone. Three
things are actually wrong: the week-8 deload does not deload, there is no taper before the
week-12 test, and accessory volume (52 hard sets/week) is roughly 50% larger than the main-lift
volume it supports — which is exactly the budget conditioning needs.

Two facts that frame everything: `TrainingMax = 0.9 × Epley e1RM`, so every percentage below is
**%TM = 0.9 × %1RM**. And `AdaptiveEngine` applies a capped per-session delta on top of the
percentage, so the printed percentages are a floor, not a ceiling.

---

## 1. The actual prescription

### 1.1 Main lifts, sets × reps @ %TM (%1RM in brackets where it matters)

| Session | Lift | Wk 1 | Wk 2 | Wk 3 | Wk 4 (DL) |
|---|---|---|---|---|---|
| A | Back squat | 5×5 @72 | 5×5 @75 | 5×5 @78 | 3×5 @65 |
| A | Bench | 5×5 @72 | 5×5 @75 | 5×5 @78 | 3×5 @65 |
| B | Front squat *(speed)* | 5×3 @60 | 5×3 @62 | 5×3 @65 | 3×3 @55 |
| B | OH press | 5×5 @70 | 5×5 @72 | 5×5 @75 | 3×5 @62 |
| C | Deadlift | 4×5 @70 | 4×5 @72 | 4×5 @75 | 3×5 @62 |
| D | Back squat | 3×3 @80 | 3×3 @82 | 3×3 @85 | 2×3 @70 |
| D | Bench | 5×3 @80 | 5×3 @82 | 5×3 @85 | 3×3 @70 |
| E | Front squat | 4×6 @65 | 4×6 @67 | 4×6 @70 | 3×6 @58 |
| E | OH press | 4×8 @62 | 4×8 @64 | 4×8 @66 | 3×8 @55 |

| Session | Lift | Wk 5 | Wk 6 | Wk 7 | Wk 8 (DL) |
|---|---|---|---|---|---|
| A | Back squat | 6×5 @75 | 6×5 @77 | 6×5 @80 | 3×5 @65 |
| A | Bench | 6×5 @75 | 6×5 @77 | 6×5 @80 | 3×5 @65 |
| B | Front squat *(speed)* | 5×3 @62 | 5×3 @65 | 5×3 @67 | **5**×3 @55 |
| B | OH press | 5×5 @72 | 5×5 @75 | 5×5 @77 | **5**×5 @62 |
| C | Deadlift | 5×5 @72 | 5×5 @75 | 5×5 @77 | 3×5 @62 |
| D | Back squat | 4×3 @82 | 4×3 @85 | 4×3 @87 | **4**×3 @70 |
| D | Bench | 5×3 @82 | 5×3 @85 | 5×3 @87 | **5**×3 @70 |
| E | Front squat | 4×6 @67 | 4×6 @70 | 4×6 @72 | **4**×6 @58 |
| E | OH press | 4×8 @64 | 4×8 @66 | 4×8 @68 | **4**×8 @55 |

Bold = set count **not** reduced in the deload week. See §2.3.

| Session | Lift | Wk 9 | Wk 10 | Wk 11 | Wk 12 (test) |
|---|---|---|---|---|---|
| A | Back squat | 5×3 @82 | 5×3 @85 | 5×3 @87 | **top triple** |
| A | Bench | 5×3 @82 | 5×3 @85 | 5×3 @87 | **top triple** |
| B | Front squat *(speed)* | 4×3 @65 | 4×3 @67 | 4×3 @70 | 4×3 @55 |
| B | OH press | 5×3 @80 | 5×3 @82 | 5×3 @85 | **top triple** |
| C | Deadlift | 4×3 @80 | 4×3 @82 | 4×3 @85 | **top triple** |
| D | Back squat | 1×3 @90 + 3×5 @75 | 1×3 @92 + 3×5 @75 | 1×3 @95 + 3×5 @75 | 2×5 @60 |
| D | Bench | 1×3 @90 + 3×5 @75 | 1×3 @92 + 3×5 @75 | 1×3 @95 + 3×5 @75 | 2×5 @60 |
| E | Front squat | 4×5 @70 | 4×5 @72 | 4×5 @75 | 4×5 @45 |
| E | OH press | 4×6 @68 | 4×6 @70 | 4×6 @72 | 4×6 @45 |

Peak prescribed intensity in the whole cycle = **95 %TM = 85.5 %1RM** for a triple (wk 11, D).
Session A never exceeds 80 %TM = **72 %1RM** for 5s in blocks 1–2.

### 1.2 Hard sets per week, by movement pattern

Counted with the app's own rule (`Exercise.isHard`: `speed`-tagged sets and pattern-less
accessories like neck isometrics are excluded). Accessory set counts follow `setsByBlock`,
with the −1 (deload) / −2 (test week) adjustments applied.

| Week | squat | hinge | press | vpull | hpull | carry | **total** |
|---|---|---|---|---|---|---|---|
| 1–3 | 15 | 16 | 26 | 10 | 14 | 6 | **87** |
| 4 (DL) | 10 | 12 | 17 | 7 | 11 | 4 | **61** |
| 5–7 | 17 | 17 | 27 | 11 | 14 | 7 | **93** |
| 8 (DL) | 13 | 12 | 22 | 8 | 11 | 5 | **71** |
| 9–11 | 16 | 14 | 25 | 10 | 12 | 6 | **83** |
| 12 (test) | 8 | 5 | 11 | 4 | 6 | 2 | **36** |

Split of a loading week: **~35–38 main-lift hard sets, ~48–55 accessory hard sets.**

### 1.3 Hard sets per *lift* per week (loading weeks)

| Lift | Freq/wk | Block 1 | Block 2 | Block 3 |
|---|---|---|---|---|
| Back squat | 2 (A, D) | 8 | 10 | 9 (5 + 1 top + 3 back-off) |
| Front squat | 2 (B, E) | 4 hard + 5 speed | 4 + 5 | 4 + 4 |
| Bench | 2 (A, D) | 10 | 11 | 9 |
| OH press | 2 (B, E) | 9 | 9 | 9 |
| Deadlift | 1 (C) | 4 | 5 | 4 |

---

## 2. Audit against the evidence

### 2.1 Weekly set counts — main lifts are correct, accessories are not

Per-lift main volume sits at **8–11 hard sets/week for every lift except the deadlift**. That is
precisely the band where the dose–response meta-analyses stop showing further return for
*strength*: Ralston et al. (2017, *Sports Med* 47:2585–2601) found 5–9 and ≥10 weekly sets both
beat <5, with no reliable separation between the two in trained lifters; Schoenfeld, Ogborn &
Krieger (2017, *J Sports Sci* 35:1073–1082) show the continued dose–response mainly for
hypertrophy. Deadlift at 4–5 sets is deliberately lower, which is defensible on axial-fatigue
grounds and is supported downstream by 2×/week RDL plus swings.
**Verdict: correct. Do not change main-lift set counts.** (Grade: strong.)

The problem is upstream of that. Total weekly hard sets are **87–93**, of which **~52 are
accessories**. Pressing alone is **26–27 hard sets/week** (bench 11 + OHP 9 + incline 4 + dips 3
in block 2), against 24–25 total pulling sets. Two objections:

- Volume ceiling. 18 horizontal-press sets/week is above the band any meta-analysis has shown a
  strength return for (Ralston 2017), and above the 12–20 set/muscle/week range Baz-Valle et al.
  (2022, *J Hum Kinet* 81:199–210) propose as an upper working bound for hypertrophy.
- Specificity. Judo's upper-body performance discriminators are isometric grip endurance and
  dynamic pulling, not pressing (Franchini, Del Vecchio, Matsushigue & Artioli 2011, *Sports Med*
  41:147–166). A pull:press ratio below 1.0 is the wrong way round for this athlete.
  (Grade: moderate.)

Session A in block 2 is 24 working sets with 180 s prescribed rest on 12 of them
(`LoadMath.restSeconds`). That is ≥36 min of rest before a single rep is performed. The template
says `duration: "~70 min"`. The label is not achievable. (Grade: arithmetic.)

### 2.2 Intensity progression — sensible, and self-correcting

Within-block ramps are +2 to +3 percentage points/week, and the block-to-block hand-off is
coherent: D-session squat runs 80→85 (B1), 82→87 (B2), 90→95 with back-offs (B3). Block 2 week 5
starts *below* block 1 week 3 on session A (75 vs 78 %TM) while adding a set — a textbook
volume-up/intensity-down accumulation step.

The apparent weakness — session A tops out at 72 %1RM for 5s, i.e. ~4 RIR, which is under the
~80–85 %1RM mean intensity Rhea et al. (2003, *MSSE* 35:456–464) and Peterson, Rhea & Alvar
(2004, *JSCR* 18:377–382) identify as optimal for trained lifters — is largely answered by the
architecture: `AdaptiveEngine.advice` adds a capped, e1RM-anchored delta on top of the
percentage, so real intensity drifts upward against a fixed floor. I would **not** raise the
printed percentages. Doing so would double-count with the engine and break the "week 1 should
feel almost too light" intent, which is itself sound.
**Verdict: leave the percentages alone.** (Grade: moderate.)

### 2.3 Deloads — right frequency, and one is broken

Frequency is 3:1 in every block. The honest position is that *planned* deloads have thin
evidence: Coleman et al. (2024, *PeerJ* 12:e16777) randomised a one-week deload mid-programme and
found no adaptation benefit (if anything a small cost), and Ogasawara et al. (2013, *Eur J Appl
Physiol* 113:975–985) show periodic unloading is not penalised over 6 months. So 3:1 is
*harmless and defensible*, not *proven*. Do not deepen it, do not add more of them.
(Grade: weak — hence, leave as is.)

But **week 8 does not deload the way week 4 does**, and it is the deload that matters most
because it follows the highest-volume block:

| | preceding load week | deload week | reduction |
|---|---|---|---|
| Block 1 | 87 sets (wk 3) | 61 sets (wk 4) | **−30 %** |
| Block 2 | 93 sets (wk 7) | 71 sets (wk 8) | **−24 %** |

The cause is a data defect, not a design choice. In block 2, sessions B, D and E declare
`sets:` with the `ExpressibleByIntegerLiteral` constant form (`sets: 5`, `sets: 4`), which
expands to four identical weeks — so week 8 keeps the loading-week set count and only drops the
percentage. Concretely, week 8 session D squat is **4×3 @70**, while the block-1 equivalent
(week 4) is **2×3 @70**. Accessories still deload correctly (that path is handled in
`exercises(forSession:)` by `isEasy`), which is why the defect is easy to miss.

### 2.4 Week-12 testing — the test protocol is right, the run-in is not

**The protocol is appropriate.** A top triple, converted by Epley and multiplied by 0.9 to seed
the next cycle's TM, is the right call: multi-RM prediction error is small at 3 reps and grows
with rep count (Reynolds, Gordon & Robergs 2006, *JSCR* 20:584–592), and a 3RM carries far less
injury and technical-failure risk than a true single for an athlete about to return to the mat.
Spreading four tests across A (squat, bench), B (press) and C (deadlift) is also fine. **Do not
change the test itself.** (Grade: strong.)

**The run-in is wrong.** Session A of week 12 — the squat and bench test — is the *first* session
after week 11, whose D session is a 95 %TM triple plus 3×5 @75 back-off, and whose E session is
4×5 @75 front squat plus 4×6 press plus RDL, rows and swings. There is no taper: the athlete
walks into a max test off the single heaviest week of the cycle, with one or two days' gap.

The taper literature for maximal strength is consistent on the direction and rough magnitude: cut
volume substantially (~40–60 %) over 1–2 weeks while *maintaining* intensity and frequency
(Pritchard, Keogh, Barnes & McGuigan 2015, *Strength Cond J* 37:72–83; Travis, Mujika, Gentles,
Stone & Bazyler 2020, *Sports* 8:125; Bazyler et al. 2017, *JSCR* 31:2785–2793). Bosquet et al.
(2007, *MSSE* 39:1358–1365) is the largest taper meta-analysis but is endurance-weighted, so I
lean on the strength-specific reviews. This is the single largest available improvement to the
periodisation, and it is a pure data change.

### 2.5 Structure: block vs DUP vs undulating

The honest answer is that **the model does not matter much, so the current one should stay.**
Moesgaard et al. (2022, *Sports Med* 52:1647–1666) volume-equated block, DUP and linear
programmes and found no significant difference in strength or hypertrophy. Harries, Lubans &
Callister (2015, *JSCR* 29:1113–1125) and Grgic et al. (2017, *PeerJ* 5:e3695) reach the same
verdict for linear vs DUP. What *does* separate programmes is periodised vs non-periodised
(Williams et al. 2017, *Sports Med* 47:2083–2100, small but real effect favouring periodisation),
and Chassis is clearly periodised.

Worth noting: this programme is not a pure block model anyway. It is **weekly undulating within a
block-sequenced shell** — session A (5s at moderate %), D (3s at high %), E (6–8s at low %) run
concurrently every week, and the block sequence shifts the centre of gravity accumulation →
volume → intensity. That hybrid is exactly what Bartolomei et al. (2014, *JSCR* 28:990–997) found
performs at least as well as traditional periodisation in trained lifters. The one theoretical
argument for restructuring — phase potentiation, where the final block converts strength to
power for the sport (DeWeese, Hornsby, Stone & Stone 2015, *J Sport Health Sci* 4:308–317 and
318–324) — is coherent but thinly evidenced (grade: weak-to-moderate), and does not justify
rebuilding three blocks that work.

**Verdict: do not restructure. Blocks 1 and 2 being near-duplicates (5×5 @72–78 vs 6×5 @75–80) is
not a defect; it is a legitimate small overreach step.** (Grade: strong, in the sense that the
evidence is strong that changing it buys nothing.)

### 2.6 Exercise selection and frequency per lift

Frequency is **2×/week for four of the five main lifts, 1× for the deadlift.** Grgic et al. (2018,
*Sports Med* 48:1207–1220) meta-analysed strength outcomes across frequencies and found the
effect disappears once weekly volume is equated — frequency is a scheduling variable, not a
dose variable. So 2× is adequate, and 1× deadlift is fine. **Nothing to change here.**
(Grade: strong.)

What selection gets right, and should not be touched:
- **Grip.** Towel pull-ups (set ends when the hands open), suitcase carry, farmer carry. This is
  the most judo-relevant thing in the programme and it is done with a towel and dumbbells.
  Franchini 2011 identifies isometric grip endurance as a discriminating quality.
- **Neck isometrics.** Zero equipment, two minutes, correctly excluded from hard-set counts
  (`pattern: nil`). The evidence linking neck strength to concussion/impact outcomes is weak, but
  the cost is also ~zero, so it stays.
- **Unilateral lower body.** Bulgarian split squat 3×10/leg addresses the asymmetry a bilateral
  squat hides. Keep.
- **Kettlebell/dumbbell swings** 4–5×20 on 30 s work / 30 s rest — currently the only ballistic
  hip extension and the only interval-shaped work in the programme.

What is missing, in periodisation terms:
- **No true high-velocity stimulus.** The "speed" front squat at 60–70 %TM is 54–63 %1RM in a
  non-ballistic lift, where the bar must be decelerated over the final third of the range. That is
  speed-*strength*, not power. Peak mechanical power in squat-pattern movements occurs in
  ballistic variants at much lower external loads (Cormie, McGuigan & Newton 2011, *Sports Med*
  41:17–38), and weightlifting derivatives are the other well-supported option
  (Suchomel, Comfort & Lake 2017, *Strength Cond J* 39:10–20). Rate of force development is
  developed by both heavy and ballistic work, but ballistic work contributes the early-phase RFD
  that a judo throw actually uses (Blazevich et al. 2020, *Sports Med* 50:943–963).
  (Grade: moderate.)
- **No conditioning at all**, which is the known gap and not my brief — except for one
  periodisation-side constraint, given below as change #4.

---

## 3. Recommended changes

Ordered by strength of case. Everything here is a change to `Programme.swift` data only; nothing
touches `exercises(forSession:)`, `SessionMeta`, the adaptive engine, or any type.

---

**1. Fix the week-8 deload. (Grade: strong — this is a defect, not a preference.)**

In block "Volume", sessions B, D and E use the constant-integer `sets:` form, so week 8 keeps
loading-week set counts. Replace with explicit four-week arrays so the deload matches block 1's
shape (~−30 % sets, not −24 %):

| Line | Current | Change to |
|---|---|---|
| 108 | `.front, sets: 5` | `sets: [5, 5, 5, 3]` |
| 109 | `.press, sets: 5` | `sets: [5, 5, 5, 3]` |
| 111 | `.squat, sets: 4` | `sets: [4, 4, 4, 2]` |
| 112 | `.bench, sets: 5` | `sets: [5, 5, 5, 3]` |
| 113 | `.front, sets: 4` | `sets: [4, 4, 4, 3]` |
| 114 | `.press, sets: 4` | `sets: [4, 4, 4, 3]` |

Week 8 then falls to **63 hard sets** (−32 % from week 7, against block 1's −30 %), so the deeper
block finally gets the deeper unload. Main-lift sets in week 8 drop from 24 to 16. Rationale is internal consistency plus the general taper/unload
direction (Pritchard 2015). A deload that is shallower than the one after an easier block is
indefensible under any model.

*Test impact:* any test asserting week-8 set counts will need updating. Check
`ChassisTests/ProgrammeTests.swift` before editing.

---

**2. Turn week 11 into a real taper. (Grade: strong — largest single win.)**

Keep the intensity, cut the volume. In block "Sharpen", make week 4-of-block arrays carry a
week-3 taper instead of a flat loading week. Concretely:

| Line | Lift/session | Current wk 9–11 | Change wk 11 to |
|---|---|---|---|
| 120 | A back squat | `sets: 5` @ 82/85/87 | `sets: [5, 5, 2, 0]` — 2×3 @87 |
| 121 | A bench | `sets: 5` @ 82/85/87 | `sets: [5, 5, 2, 0]` — 2×3 @87 |
| 123 | B OH press | `sets: 5` @ 80/82/85 | `sets: [5, 5, 2, 0]` — 2×3 @85 |
| 124 | C deadlift | `sets: 4` @ 80/82/85 | `sets: [4, 4, 2, 0]` — 2×3 @85 |
| 126, 128 | D back-off (squat, bench) | `sets: [3, 3, 3, 0]` | `sets: [3, 3, 0, 0]` — drop the 3×5 @75 in wk 11, keep the 1×3 @95 |
| 129 | E front squat | `sets: 4` @ 70/72/75 | `sets: [4, 4, 2, 4]` |
| 130 | E OH press | `sets: 4` @ 68/70/72 | `sets: [4, 4, 2, 4]` |

Plus: extend the accessory reduction to week 11. The cheapest way that does not touch types is
to treat week 11 like a deload for accessories only — but `isEasy` is derived from
`easyWeekInBlock`, so either accept accessories staying at loading volume in week 11, or add a
`taperWeekInBlock: Int?` to `Block` (a two-line, non-breaking addition, default `nil`).

Net effect, computed: **main-lift hard sets in week 11 fall from 35 to 14 (−60 %)**, with every
top-end percentage untouched (87 / 85 / 95 %TM all preserved). Whole-week total falls 83 → 62
(−25 %) if accessories stay put, or 83 → ~52 (−37 %) with the accessory taper above. The
accessory half of this change is what moves the total into the evidenced band, so it is worth the
two-line `taperWeekInBlock` addition rather than being dropped. This is the exact
prescription in Pritchard et al. (2015, *Strength Cond J* 37:72–83) and Travis et al. (2020,
*Sports* 8:125): 40–60 % volume reduction, intensity and frequency maintained, 1–2 weeks.

---

**3. Cut ~10 accessory hard sets per week, all of them pressing or redundant pulling.
(Grade: moderate.)**

| Line | Accessory | Current `setsByBlock` | Change to | Why |
|---|---|---|---|---|
| 170 | Incline bench (C) | `[4, 4, 4]` | `[2, 2, 2]` | Press pattern is 26–27 sets/wk against 24–25 pulling; Ralston 2017 shows no strength return above ~10 sets/muscle/wk, and pressing is the least judo-relevant pattern (Franchini 2011). |
| 140 | Barbell row (A) | `[5, 5, 4]` | `[4, 4, 4]` | Session A is 24 sets in a "~70 min" template. |
| 188 | Pendlay row (D) | `[5, 5, 4]` | `[4, 4, 4]` | Same; hpull is already 12–14 sets/wk across three sessions. |
| 173 | Pull-ups (C) | `[4, 4, 4]` | unchanged | Vertical pull is the judo-relevant one. Keep. |

This lands the loading week at ~78–83 hard sets and flips the ratio to pull-dominant
(press ~21, pull ~23). It also fixes the session-A duration claim. **Do not cut carries, towel
pull-ups, swings or the split squat** — those are the judo-specific content.

---

**4. Spend the freed volume on conditioning, not on more lifting. (Grade: moderate.)**

Not my brief to design, but it *is* a periodisation constraint: adding conditioning on top of 87–93
hard sets/week is the interference scenario, not the concurrent-training scenario. Wilson et al.
(2012, *JSCR* 26:2293–2307) show the interference effect scales with the frequency and duration of
the endurance work relative to the resistance load, and Franchini, Cormack & Takito (2019, *JSCR*
33:242–252) show HIIT improves combat-sport performance measures at low weekly doses. Whatever the
conditioning reviewer proposes should be **volume-neutral** against change #3, and should sit in
sessions B and C (the ones with the lowest main-lift fatigue cost), never adjacent to session D.

---

**5. Add one ballistic lower-body accessory; do not touch the speed front squat.
(Grade: moderate.)**

Add to session B, `accessories`, before the RDL:

```swift
Accessory(name: "Barbell jump squat", setsByBlock: [4, 4, 3], repText: "3", pattern: nil,
          cue: "Bar on the back, 20–30 kg total. Every rep leaves the floor. Reset between reps — this is not a set of squats.",
          substitution: "Bodyweight countermovement jumps, same sets and reps")
```

`pattern: nil` keeps it out of the hard-set count (same treatment as neck isometrics), which is
correct — it is a neural stimulus, not a volume stimulus. Peak power in squat-pattern movements
occurs in ballistic variants at low external load (Cormie et al. 2011, *Sports Med* 41:17–38);
early-phase RFD, which is what a throw entry uses, responds to ballistic more than to heavy work
alone (Blazevich et al. 2020, *Sports Med* 50:943–963). Loaded jumps need only a barbell and are
in scope. Keep the existing 60–70 %TM front squat — it is a legitimate technical/positional
stimulus, just not a power one, and the `speed` tag already excludes it from volume counts.

---

**6. Make the front squat a test lift in session E of week 12. (Grade: weak-to-moderate —
measurement hygiene, no training claim.)**

Front squat is the only lift with a TM that is never re-derived from a test; its TM can only move
by manual entry or engine drift. Line 129:

```swift
MainSpec(.front, sets: 4, reps: 5, percent: [70, 72, 75, 0], isTestLift: true)
```

Session E is the last session of week 12, so it is the correct slot: the four existing tests are
already done. Rationale is that a 3RM prediction is accurate enough to seed a TM (Reynolds et al.
2006, *JSCR* 20:584–592) and an untested TM cannot be.

---

**7. Correct the session-A duration label. (Grade: arithmetic, not evidence.)**

Line 136: `duration: "~70 min"`. Even after change #3, session A in block 2 is 22 sets with 180 s
rest on 12 of them. Either `"~85 min"`, or accept that the number is decorative. Ramon will notice
the discrepancy on his first block-2 week; better it is right in the data.

---

## 4. Explicitly leave alone

Stated plainly, because "changing a working programme needs a stronger case than leaving it":

1. **Main-lift set counts** (8–11/lift/week). In the correct band (Ralston 2017). No change.
2. **All prescribed percentages.** They are a floor that `AdaptiveEngine` raises. Raising them in
   the data would double-count. No change.
3. **Deadlift at 1×/week, 4–5 sets.** Frequency is not an independent dose variable when volume is
   equated (Grgic et al. 2018, *Sports Med* 48:1207–1220). No change.
4. **The three-block accumulation → volume → intensity shell, and the weekly A/D/E undulation
   inside it.** Model choice does not separate outcomes when volume is equated (Moesgaard et al.
   2022, *Sports Med* 52:1647–1666; Harries et al. 2015; Grgic et al. 2017). No change.
5. **3:1 deload frequency.** Weakly evidenced in either direction (Coleman et al. 2024, *PeerJ*
   12:e16777; Ogasawara et al. 2013). Harmless. Fix week 8's depth (#1), do not add more.
6. **The week-12 top-triple test protocol.** Right rep range, right risk profile, right
   TM-seeding maths. No change.
7. **Grip work, carries, neck isometrics, split squats, swings.** The judo-specific content, all
   achievable with a towel, dumbbells and a bar. No change.
