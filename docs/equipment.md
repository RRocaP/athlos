# Chassis — equipment audit

Scope: every exercise, cue, substitution and user-facing string in
`/Users/ramon/Chassis/Chassis/Model/Programme.swift` and
`/Users/ramon/Chassis/Chassis/Model/Copy.swift`, plus a repo-wide grep for judo/partner kit.

Permitted kit (from the brief): barbell + plates, dumbbells, pull-up bar, bench (flat, and
adjustable is assumed only where flagged), rack, treadmill, stationary bike/rower, ordinary
machines (cable stack, pulldown, leg press etc.), towel, dip belt, neck harness. Nothing else.

Verdict up front: **the programme is already almost fully equipment-legal.** No gi, no judo belt,
no elastic or resistance band, no partner drill, no mat work exists anywhere in the prescription.
Five items need attention, and four of those are substitution strings rather than the prescribed
exercise itself. One item (kettlebell swings) is the only primary prescription that names kit
outside the declared list.

---

## 1. Full inventory

### Main lifts (Programme.blocks — all three blocks, sessions A–E)

| Exercise | Where | Kit required | Status |
|---|---|---|---|
| Back squat | A, D (all blocks) | Barbell, plates, rack | Compliant |
| Front squat | B, E (all blocks) | Barbell, plates, rack | Compliant |
| Bench press | A, D (all blocks) | Barbell, plates, flat bench, rack | Compliant |
| Deadlift | C (all blocks) | Barbell, plates, floor | Compliant |
| Overhead press | B, E (all blocks) | Barbell, plates, rack | Compliant |
| Back-off sets (Sharpen D) | D, block 3 | Same as above | Compliant |
| Week-12 test triples | all test lifts | Same as above | Compliant |

No main lift requires anything beyond a bar, plates and a rack. Nothing to change.

### Accessories and their coded substitutions

| # | Exercise | Session | Kit required | Coded substitution | Kit the substitution requires | Status |
|---|---|---|---|---|---|---|
| 1 | Barbell row | A | Barbell, plates | Chest-supported row | Chest-supported row machine / incline bench + DBs | Compliant |
| 2 | Weighted chin-ups | A | Pull-up bar; dumbbell **or dip belt** | Chin-ups, 3 × max | Pull-up bar | Compliant (dip belt is declared kit) |
| 3 | Suitcase carry | A | One heavy dumbbell; ~40 m of floor | "Heavy dumbbell, same distance" | Dumbbell | **Ambiguous** (implement unnamed) + **flag: 40 m walkway** |
| 4 | Romanian deadlift | B | Barbell, plates | Single-leg RDL, 8/side | Barbell or DB | Compliant |
| 5 | Towel pull-ups | B | Pull-up bar + **one towel** | "Thick-bar or fat-grip chins" | **Fat grips / axle bar — NOT declared kit** | **Primary compliant, substitution non-compliant** |
| 6 | Neck isometrics | B | Cue says palm-on-head → **none** | "Head into a folded towel against a wall" | Towel, wall | **Ambiguous but partner-free; see §2.1** |
| 7 | Incline bench | C | Barbell, plates, **adjustable bench at 30°** | Dumbbell incline press | Dumbbells, adjustable bench | Compliant if the bench adjusts; flagged as an assumption |
| 8 | Pull-ups | C | Pull-up bar | Lat pulldown, 4 × 10 | Pulldown machine | Compliant |
| 9 | Bulgarian split squat | C | Bench, dumbbells | Walking lunge, 3 × 20 steps | Dumbbells, floor space | Compliant |
| 10 | Farmer carry | C | Two dumbbells; ~40 m | "Trap-bar or dumbbell carry" | **Trap bar not declared** — but DB alternative is in the same string | Compliant via the DB half; **flag: 40 m walkway** |
| 11 | Pendlay row | D | Barbell, plates, floor | Barbell row from the hang | Barbell | Compliant |
| 12 | Dips | D | **Parallel/dip bars — not on the declared list**; dip belt to load | Close-grip bench, 3 × 10 | Barbell, bench | **Flag: dip station not guaranteed**; legal fallback already present |
| 13 | Romanian deadlift | E | Barbell, plates | Dumbbell RDL | Dumbbells | Compliant |
| 14 | Chest-supported row | E | Chest-supported row machine or incline bench + DBs | Seated cable row | Cable stack | Compliant |
| 15 | **Kettlebell swings** | E | **Kettlebell — not on the declared list** | Dumbbell swing, same timing | Dumbbell | **Flag: primary names undeclared kit** |

### Repo-wide search for prohibited kit

Grepped the whole app for `judo`, `gi`, `belt`, `band`, `partner`, `mat`, `uchi`, `kumi`, `sled`,
`prowler`, `elastic`:

- **No partner drill, no gi work, no belt work, no mat work anywhere in the prescription.** Clean.
- `Features/Forge/ArmourArt.swift` and `ArmourSlotIcon.swift` contain "cloth gi", "belt",
  "brow band", "bands" — these are **vector-drawing variable names and comments for the samurai
  armour reward art**. They are cosmetic and must NOT be touched by the rewrite.
- `DerivedMetrics.swift` / `VolumePanel.swift` use `band` in the sense of a load-classification
  band. Unrelated to resistance bands. Leave alone.
- `_quarantine/ChassisTests/Fixtures.swift:612` uses `Readiness(sleep:sore:mat:)` — `mat` here is a
  stale parameter label from a superseded readiness type in a quarantined (non-building) test. Not
  judo mat time. The shipping type is `ReadinessCheck(sleep:soreness:otherLoad:)`, which is
  sport-neutral and needs no change.
- `Domain.swift:145` comment ("Speed work and neck isometrics do not [count as hard sets]") is the
  only model-layer coupling to the neck item. If §2.1 is adopted, that rule needs revisiting,
  because harness-loaded neck work *is* a hard set.

---

## 2. Flagged items, with replacements

### 2.1 Neck isometrics — ambiguous, and the ambiguity matters

**Current text.** Name: "Neck isometrics". Cue: *"Palm flat against the head — front, back, each
side. Push, hold, nothing moves."* Substitution: *"Head into a folded towel against a wall."*
`Copy.cuts` also advertises it as *"two minutes, no kit, the cheapest item in the program."*

**Reading.** The cue disambiguates it: this is **self-resisted manual isometric**, not partner-
applied and not harness-loaded. So it is already equipment-legal and partner-free. The problem is
not legality — it is that a self-resisted isometric has no measurable load and therefore no
progression, which is the one thing this programme's engine is built to do.

**Why the item belongs at all.** Neck strength is one of the few genuinely judo-specific physical
qualities trainable alone in a commercial gym: cervical strength is inversely associated with
head-injury risk in observational cohorts (Collins et al. 2014, *J Prim Prev*), and judo has
documented head-impact exposure from being thrown. Grade: **moderate** for the association,
**weak** for the causal injury-reduction claim.

**Replacement.** Keep the item; make the *loaded* version the primary and the self-resisted version
the fallback:

- **Primary — neck harness extension/flexion**, 2–3 × 10–15, load progressed like any accessory.
  Conley et al. 1997 (*Med Sci Sports Exerc* 29:1361) showed 12 weeks of head-strap resistance
  training increased neck-extensor muscle cross-sectional area, i.e. loaded neck work produces
  structural adaptation. Evidence grade: **moderate** for hypertrophy/strength from progressive
  loaded neck training.
- **Fallback — self-resisted isometrics**, unchanged text, for days without the harness. Geary
  et al. 2013 (*J Sports Sci* 31:1181) found manual/self-resisted isometric protocols do raise
  neck strength, so the fallback is not empty — it just cannot be progressed. Grade: **weak-to-
  moderate**.

**Knock-on edits if adopted:** the `Copy.cuts` line "two minutes, no kit" becomes false, and
`Domain.swift:145` excludes neck work from hard-set counting.

### 2.2 Towel pull-ups — primary fine, substitution illegal

**Current.** Primary needs one towel over the bar. A towel is declared kit → **compliant, keep**.
The substitution *"Thick-bar or fat-grip chins"* requires an axle bar or Fat Gripz, neither of which
a normal commercial gym has and neither of which is on the declared list.

**Replacement substitution:** *"Two towels, one per hand, or a single-towel hang for the same total
time."* Same implement, same failure mode (the hands open before the back does), zero new kit.

**Evidence.** Grip endurance is a defensible judo target: Bonitch-Góngora et al. 2012 (*J Strength
Cond Res* 26:1863) recorded progressive loss of maximal isometric handgrip strength across
successive simulated judo matches, and Franchini et al. 2011 (*Sports Med* 41:147) identify
handgrip endurance as a discriminating quality in judoka. Grade: **moderate** that grip endurance
matters for judo; **weak** for any specific towel protocol, since the towel-vs-fat-grip equivalence
has not been studied. Say so in the copy rather than implying it has.

### 2.3 Kettlebell swings — the only primary naming undeclared kit

**Current.** Session E, 5/5/4 × 20, cue "30 s work, 30 s rest, straight through". Substitution
already reads "Dumbbell swing, same timing".

**Replacement.** Simply **invert the pair**: prescribe *dumbbell swing* as the primary and note the
kettlebell as the preferred implement where one exists. Nothing else changes — same hinge, same
timing, same intent.

**Evidence.** Lake & Lauder 2012 (*J Strength Cond Res* 26:2228) showed six weeks of kettlebell
swing training improved maximum and explosive strength, so the swing itself is defensible as
loaded ballistic hinge work. The dumbbell-vs-kettlebell equivalence has not been tested directly;
the implement difference is a handle geometry change on the same movement. Grade: **moderate** for
the swing, **weak** (untested, but mechanically near-identical) for the implement swap.

### 2.4 Dips — dip station is not on the declared list

**Current.** Session D, 3 × 8–12, "add weight once 12 is easy" (dip belt — declared kit).
Parallel bars are near-universal in commercial gyms but were not listed, and some racks have no dip
attachment.

**Replacement.** Keep dips as primary. The existing substitution — **close-grip bench, 3 × 10** —
is already fully legal and preserves the pattern (loaded horizontal/incline-decline press with
tucked elbows). No change needed beyond keeping that fallback prominent.

**Evidence.** No trial compares dips with close-grip bench for strength outcomes; the substitution
is justified on shared movement pattern and prime movers only. Grade: **weak**, and it should not
be presented as more.

### 2.5 Carries — the distance, not the implement, is the problem

**Current.** Suitcase carry 40 m/side (A), farmer carry 40 m (C). Both are equipment-legal — a
dumbbell in one or both hands. Two smaller issues:

1. **Implement is unnamed in the suitcase carry primary** ("one heavy weight"). Make it explicit:
   *one heavy dumbbell*. The substitution string already says dumbbell, so the primary should too.
2. **40 m of clear floor does not exist in many commercial gyms.** Replace the distance spec with
   an equivalent that survives a crowded floor: *"40 m, or 4 × 10 m shuttle, or 45 s continuous."*
3. The farmer-carry substitution mentions a **trap bar** (not declared kit), but the same string
   offers "or dumbbell carry", so it is legal as written. Trimming "trap-bar" is optional.

**Evidence.** McGill, McDermott & Fenwick 2009 (*J Strength Cond Res* 23:1148) measured trunk
muscle activation and lumbar loading during strongman events including the farmer walk and
suitcase carry, and showed the one-sided carry produces high asymmetric frontal-plane trunk demand
— which is the stated rationale in the cue. Grade: **moderate** for carries as loaded trunk
training; the 40 m figure itself is arbitrary and not evidence-derived.

### 2.6 Incline bench at 30° — an assumption worth stating

Requires an **adjustable** bench. Most commercial gyms have one; the declared kit list said only
"bench". If adjustability is not guaranteed, the coded substitution (dumbbell incline press) has
the same dependency. A genuinely flat-bench-only fallback would be **close-grip or wide-grip flat
bench**. Saeterbakken, van den Tillaar & Fimland 2011 (*J Sports Sci* 29:533) compared 6RM barbell,
dumbbell and Smith-machine bench and found comparable prime-mover activation at different absolute
loads, which supports the barbell↔dumbbell half of the swap. Grade: **moderate** for
barbell↔dumbbell equivalence; **weak** for incline↔flat, since the angle changes the emphasis.

---

## 3. Explicitly compliant — do not churn these

The following are correct as written and the rewrite should leave them untouched:

- **All five main lifts, all percentages, all blocks.** Barbell, plates, rack only.
- **Barbell row, Pendlay row, Romanian deadlift (both sessions).** Barbell only. The
  chest-supported-row and DB-RDL substitutions are legal.
- **Chest-supported row → seated cable row.** Both are ordinary-machine work. Note that Fenwick,
  Brown & McGill 2009 (*J Strength Cond Res* 23:350) showed rowing variants differ substantially in
  lumbar load and trunk demand, so the swap is legal but not neutral — the supported version is the
  lower-back-sparing option, which is the right default on session E after a deadlift week.
- **Pull-ups, weighted chin-ups, and the dip-belt / dumbbell-between-the-feet loading cue.**
  Pull-up bar and dip belt are both declared kit.
- **Pull-ups → lat pulldown.** Legal. Doma, Deakin & Ness 2013 (*J Strength Cond Res* 27:2261)
  found chin-up training transferred to pulldown strength but not symmetrically, so treat pulldown
  as a fallback rather than an equal. Grade: **moderate**.
- **Bulgarian split squat (bench + dumbbells) and its walking-lunge substitution.** Speirs et al.
  2016 (*J Strength Cond Res* 30:386) found unilateral and bilateral squat training produced
  comparable strength and sprint improvements, supporting the unilateral slot's inclusion.
  Grade: **moderate**.
- **`Copy.howToRun`** — seven entries, no equipment reference of any kind. Clean.
- **`Copy.cuts`** — four of five entries clean (ab wheel, face pulls, back extensions, isolation
  arm work). Only the fifth ("Kept instead") needs an edit, and only if §2.1 is adopted, because it
  claims neck isometrics need "no kit".
- **`Copy.Footer` and `Copy.Empty`.** No equipment reference. Clean.
- **All Forge/Armour art strings** (gi, belt, brow band). Cosmetic reward art, not prescription.

---

## 4. Gaps for the other auditors

Recorded here only so the equipment picture is complete, not as recommendations of mine:

- **The treadmill, bike and rower appear nowhere in the programme.** Every declared conditioning
  implement is currently unused. This matches the known gap in the brief.
- **`isHard` in `Domain.swift:145`** excludes any accessory with a `nil` movement pattern from
  fatigue counting. Neck isometrics is the only such item today. Any new conditioning item added
  without a pattern would silently be treated as free work.

---

## 5. Minimal change list

| File | Item | Change |
|---|---|---|
| Programme.swift | Session B, neck isometrics | Primary → harness-loaded; keep self-resisted text as substitution |
| Programme.swift | Session B, towel pull-ups | Substitution → "two towels, one per hand, or a single-towel hang, same total time" (drop fat-grip) |
| Programme.swift | Session E, kettlebell swings | Rename primary → "Dumbbell swing"; kettlebell noted as the preferred implement |
| Programme.swift | Session A, suitcase carry | Name the implement (dumbbell); distance → "40 m, or 4 × 10 m shuttle, or 45 s" |
| Programme.swift | Session C, farmer carry | Same distance alternative; optionally drop "trap-bar" from the substitution |
| Programme.swift | Session C, incline bench | Add flat-bench fallback if adjustability is not assumed |
| Copy.swift | `cuts`, "Kept instead" | Drop "no kit" if the harness becomes primary |
| Domain.swift:145 | `isHard` | Revisit if neck work becomes loaded and progressive |

Everything else in both files is equipment-legal as written.
