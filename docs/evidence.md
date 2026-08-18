# Chassis — adaptive coaching: what the evidence actually supports

Date: 2026-08-18. Analyst pass, no code written.

**Headline.** The strongest defensible upgrade to Chassis is *not* AI. It is using the data the
app already discards: actual reps performed vs target, actual kg, and the four-state `feel`
rating, treated as a coarse RIR proxy, feeding an APRE/RIR-style load rule. That has RCT-level
support. Camera-based velocity, HRV readiness, ACWR and LLM programming do not clear the bar
Ramon set, for reasons given per item below.

Grading used: **Strong** = multiple RCTs plus meta-analysis, consistent direction, effect
survives control for volume/effort. **Moderate** = several small RCTs or a meta-analysis with
heterogeneity/small-n. **Weak** = mostly cross-sectional, single small trials, or evidence for a
related-but-different claim. **None** = no outcome evidence at all.

---

## 1. RPE / RIR autoregulation vs fixed percentages

**Evidence that it beats fixed % programming: WEAK-to-MODERATE. Evidence that it is at least
equal and better tolerated: MODERATE-to-STRONG.**

- Helms et al. (2018, *Frontiers in Physiology*) — RPE-based vs %1RM loading, volume-matched,
  trained lifters, n≈20. Both groups improved; RPE group had a slightly larger squat 1RM change,
  but the trial is underpowered for a between-group claim.
- Graham & Cleather (2021, *J Strength Cond Res*) — RIR autoregulation vs fixed loading, 12
  weeks, n≈16. Favoured RIR for squat 1RM. Small n, single site, not replicated.
- Huang Z. et al. (2025, *Journal of Exercise Science & Fitness*, 23(4):360–369) — systematic
  review and **network meta-analysis** comparing APRE, RPE/RIR and velocity-based RT for maximal
  strength. Autoregulated approaches rank at or above standardised percentage loading; the
  confidence intervals overlap heavily. Read it as "autoregulation is non-inferior and probably
  modestly better", not "autoregulation wins".
- Several earlier meta-analyses conclude autoregulated and standardised prescription produce
  *similar* strength gains.

**Measurement error of self-reported RIR — this is the number that governs the design.**

- Halperin et al. (2022, *Sports Medicine*, scoping review of predicting repetitions to task
  failure) and Hackett et al. (2012, 2017): **trained** lifters under-predict reps to failure by
  roughly **1–2 reps**; **novice/less-experienced** lifters by roughly **4–5 reps**.
- Error shrinks as you approach failure, and is smaller in **low-rep sets (3–5)** than in 8+ rep
  sets.
- Zourdos et al. (2016, *JSCR*) — the RIR-based RPE scale; accuracy is better in more experienced
  lifters and correlates with bar velocity.
- Helms et al. (2017, *JSCR*, self-rated accuracy of RPE-based prescription in powerlifters) —
  even competitive lifters self-report only moderate confidence in their RPE.
- Confirmed again in a 2025 back-squat study comparing experienced vs novice estimation accuracy
  (Sports/MDPI family) — novices systematically overestimate difficulty.

**Design consequence.** ±1–2 reps of noise means an RIR reading must never be trusted to set an
absolute load. It can only be trusted to pick a **direction and a small step**, and only after
**aggregating several sets**. Chassis's existing design — 4-level `feel`, counts across up to 8
recent sets, hard ±2.5/±5 kg caps — is already the statistically correct response to this noise.
Do not replace `feel` with a numeric 0–10 RPE slider: a finer scale on a ±1.5-rep-noisy signal is
false precision, and the app would then be displaying a number it did not earn.

## 2. APRE (reps-to-failure on one set dictating the next set's load)

**MODERATE.**

- Mann, Thyfault, Ivey & Sayers (2010, *JSCR* 24(7):1718–1723) — the foundational trial. 6 weeks,
  Division I college football players (n≈23), APRE vs linear periodization. APRE produced greater
  bench press and squat gains. **Caveats:** small n, 6 weeks, one population (young trained male
  athletes), and APRE's design means the APRE group very likely did more total work at higher
  effort — the trial does not isolate "autoregulation" from "harder training".
- APRE appears as a distinct node in the Huang 2025 network meta-analysis and ranks well, which
  is the closest thing to replication that exists.
- No large multi-site RCT. No trial in a 12-week 5-day-per-week hybrid template like Chassis's.

**Design consequence.** The APRE *mechanism* — performance on a set determines the next
prescription — is sound and is exactly what Chassis's coach already does, but between sessions
rather than within. Extending it to within-session next-set adjustment is defensible. Copying
APRE's "AMRAP a set to failure" literally is not: Chassis is a 12-week block with hard delta caps
and a stated conservative philosophy, and reps-to-failure raises the fatigue cost meaningfully.

## 3. Velocity-based training: velocity-loss caps and load-velocity profiles

**Velocity loss as a volume cap: MODERATE for power/speed outcomes, WEAK-to-NULL for maximal
strength. Load-velocity profiling to pick daily load: WEAK.**

- Jukic et al. (2023, *Sports Medicine* 53:177–214) — "The acute and chronic effects of
  implementing velocity loss thresholds during resistance training: a systematic review,
  meta-analysis and critical evaluation of the literature". Core finding: **the choice of VL
  threshold does not meaningfully change strength or muscular endurance gains**. Higher VL
  (>25%) favours hypertrophy; lower VL (<20–25%) favours jump/sprint/velocity-against-submaximal-
  load. The "critical evaluation" half of that paper is blunt about methodological weaknesses in
  the primary VL literature.
- Chen B-Y et al. (2024, *International Journal of Sports Science & Coaching*) — meta-analysis of
  VL thresholds on lower-limb performance, same direction.
- Pareja-Blanco et al. (2017, 2020) are the primary trials behind the VL20-vs-VL40 style
  comparisons; effects on 1RM are small and inconsistent.
- Thompson et al. (2024, *Sports Medicine*) — individual participant data meta-analysis of
  **individualised load–velocity relationships for predicting 1RM**: predictive validity is
  limited; typical absolute errors of roughly **2–4 kg in the bench press and 5–10 kg in the
  squat**, and errors depend heavily on whether the minimum velocity threshold is individualised.
  Mean-velocity variability at a fixed %1RM runs **~9–25% CV** within individuals.

**Design consequence.** For Ramon's goal (maximal strength on a barbell template), the headline
VBT claim — "cap volume at X% velocity loss and get stronger" — is **not supported for strength**.
And LV-profile 1RM prediction has an error band wider than the coach's entire delta ladder
(±2.5–5 kg), so it cannot legitimately set a daily load. This kills the two things people usually
want VBT for in an app like this, before hardware feasibility even enters.

## 4. Estimating bar velocity from a phone — camera or CoreMotion

**Camera apps: MODERATE for *some* purpose-built apps, but not reproducible in Chassis's use case.
Body/phone-worn CoreMotion: NONE — no validation supports it. This feature is dead.**

- Renner, Mitter & Baca (2024, *PLOS ONE* 19(11):e0313919) — 20 competitive powerlifters, 589
  reps, squat/bench/deadlift up to 90% of competition best. Gold standard Vicon (12 cameras,
  200 Hz); practical reference RepOne linear transducer; three iPhone SE 2022 units on tripods
  **3 m lateral to the bar with reflective markers on the bar ends**.
  - Qwik VBT: standardised bias 0–0.21, RMSE 0.01–0.04 m/s, **0 missed reps** — as good as the
    linear transducer.
  - Metric VBT: RMSE 0.04–0.14 m/s, **52 missed reps**, plus ghost reps. Valid only in bench.
  - MyLift: **175 missed reps**, including ~84% of bench press reps missed.
- Balsalobre-Fernández et al. (2018) validated the original My Lift approach, but at **240 fps
  slow motion with manual frame tagging of start and end of the concentric phase** — i.e. an
  operator-in-the-loop lab protocol, not an automatic in-set measurement.
- IMU **on the bar** (VmaxPro and similar) is genuinely valid: ICC 0.91–0.96 with small systematic
  bias vs a linear transducer. But that is a magnet-mounted bar sensor, not a phone. There is **no
  validation study showing a phone in a pocket, on an armband, or on a wrist recovers bar velocity**
  — double integration of CoreMotion accelerometer data drifts, and the phone is not on the bar.

**Design consequence — kill it.** Reproducing the one app that worked requires a tripod at a fixed
3 m lateral distance and markers on the bar, every set. The failure mode of the apps that lost
validity is *missed reps*, which is the worst possible failure for an autoregulation input: the
app would silently under-count and then advise a load change on fabricated data. And Chassis
would be displaying a velocity number it did not measure to any known accuracy. Direct violation
of Ramon's rule. Do not build camera VBT, do not build CoreMotion velocity.

## 5. Readiness questionnaires vs HRV

**Subjective wellness questionnaire: MODERATE. HealthKit HRV for predicting strength performance:
WEAK-to-NONE.**

- Saw, Main & Gastin (2016, *British Journal of Sports Medicine* 50:281–291) — systematic review,
  the anchor citation: **subjective self-report measures are more sensitive and consistent than
  common objective measures** (hormonal markers, performance tests) in reflecting acute and
  chronic training load. This directly supports keeping Chassis's sleep/soreness/other-load check
  and *not* replacing it with a sensor.
- Counter-caveat: Jeffries et al. (2020, *Sports Medicine*) — most athlete-reported wellness
  scales, including the ubiquitous 5-item ones, have never been psychometrically validated. So
  the *category* has support; any specific 3-question scale, including Chassis's, does not have
  its own validation. Treat it as a coarse directional input, which is how the coach already uses
  it (`drag` counter driving a −2.5 kg step).
- HRV in strength: the 2024 narrative review in *Journal of Functional Morphology and Kinesiology*
  (9(2):93) on HRV in strength and conditioning finds essentially no studies linking HRV to
  maximal strength gains or to next-session strength performance. HRV-guided training has decent
  support in **endurance** (Vesterinen, Kiviniemi, Javaloyes), and even there it is not a reliable
  overreaching detector. One small trial of HRV-guided resistance prescription in older women
  exists; it does not generalise to a trained male barbell lifter.
- Practical layer: Apple Watch overnight HRV is sampled sparsely and irregularly; day-to-day CV in
  rMSSD is large enough that single-day readings are near-meaningless without a 7-day rolling
  baseline, which needs months of wear to establish.

**Design consequence.** Keep the questionnaire. Do not add HealthKit HRV as a load-setting input.
If HealthKit is touched at all, the only honest use is **sleep duration** as one more subjective-
adjacent input, and even that should modulate at most one step of the existing `drag` counter.

## 6. Fitness-fatigue / impulse-response models, and ACWR

**Fitness-fatigue models: WEAK for individual prediction. ACWR: substantially discredited — do not
build.**

- Banister's impulse-response model (Banister et al. 1975; Morton, Fitz-Clarke & Banister 1990)
  is elegant and has been fitted to athlete data for 50 years. The problem is identifiability:
  Hellard et al. (2006, *Journal of Sports Sciences*) showed the fitted parameters are
  **ill-conditioned and unstable** — small changes in the data produce large swings in the fitted
  fitness/fatigue time constants. With ~60 sessions of one user's data and a training-load proxy
  as coarse as sets×reps×kg, the model is unidentifiable. Any "form" curve Chassis drew from it
  would be a number the app did not earn.
- ACWR: **actively criticised in the recent literature.**
  - Lolli et al. (2019, *BJSM*) — mathematical coupling produces spurious correlation in the
    conventional acute:chronic ratio.
  - Impellizzeri, Woodcock, Coutts, Fanchini, McCall & Vigotsky (2020, *IJSPP*) —
    "Acute:Chronic Workload Ratio: Conceptual Issues and Fundamental Pitfalls."
  - Impellizzeri et al. (2020/2021, *Sports Medicine*) — "What Role Do Chronic Workloads Play in
    the Acute to Chronic Workload Ratio? **Time to Dismiss ACWR and Its Underlying Theory**."
    Randomly generated chronic loads performed about as well as real ones.
  - Wang, Vargas, Stokes, Steele & Impellizzeri (2020, *Sports Medicine*) — lessons learned;
    the original injury-risk findings do not survive proper causal and statistical treatment.

**Design consequence.** Chassis's existing `LoadRead` band (`climbing`/`spiking` from raw
7-day and 28-day *session counts*) is a plain frequency check, and it is honest precisely because
it reports two counted numbers and does not divide them into a risk ratio. Leave it exactly as it
is. Do not compute a ratio, do not draw a "sweet spot" zone, do not produce an injury-risk score.

## 7. LLM-based coaching — does an LLM beat a deterministic autoregulation rule?

**NONE. There is no evidence. Not weak evidence — no outcome evidence at all.**

This is the most important finding in this report, so it is stated without hedging: as of
August 2026 there is **no published trial in which an LLM generating or adjusting strength
programming was compared against a well-designed deterministic autoregulation rule on a strength
outcome.** Not a superiority trial, not a non-inferiority trial, not even an uncontrolled
before-after with a comparator.

What actually exists is *plan-quality rating* studies:

- Havers et al. (2025, *Biology of Sport*) — 10 qualified coaches rated hypertrophy and maximal-
  strength plans from GPT-3.5 (ChatGPT and Copilot) and Gemini against 27 criteria on a 1–5
  scale. **Overall quality moderate; most criteria scored below 4/5.** Specific failures:
  **no explicit intensity prescription — no proximity to failure, no %1RM, no RPE**; excessive
  conservatism at the expense of effectiveness; poor differentiation between strength and
  hypertrophy goals; inability to integrate individualised intensity parameters. Inter-rater
  reliability was near zero (Fleiss' κ ≈ 0), meaning even the experts could not agree on how good
  the plans were. Conclusion: usable as a starting framework, expert supervision still required.
- Washif et al. (2024, *Biology of Sport*) — exploratory assessment of ChatGPT in resistance
  training prescription. Descriptive, no outcomes.
- A 2025 comparative evaluation across ChatGPT versions (PMC12797729) — rubric scoring by
  experts, no training outcomes.
- Repeated-generation studies show meaningful run-to-run variance in AI exercise prescriptions
  for identical inputs, i.e. the same athlete asking twice gets different programmes.
- The adjacent RCTs people cite (AI-personalised multicomponent exercise in older adults; AI
  physical-activity coaching in cancer survivors; AI vs human coaching for goal attainment) are
  **adherence and general-fitness** trials in untrained or clinical populations. None is a barbell
  strength trial, and none isolates the LLM from the fact that any structured programme beats
  none.

Note the irony in the Havers finding: the single biggest failure of LLM-generated programming is
that it **won't commit to an intensity prescription** — which is precisely the thing Chassis's
deterministic coach does well, with hard caps, on the 2.5 kg grid.

Two further blockers specific to this app:
1. `Coach.swift` states the app is fully offline with no network path. A remote LLM breaks a
   stated architectural property and introduces latency and failure modes into the pre-session
   read. On-device (Foundation Models / a small local model) avoids that but has strictly worse
   reasoning than the cloud models that scored "moderate" above.
2. An LLM cannot be audited. Chassis's coach is deterministic and its output is reproducible from
   the log. Replacing it with a generator means any number on the Train screen becomes
   unfalsifiable — the exact failure mode Ramon named.

**The one defensible LLM use, if any:** phrasing only. Deterministic rule computes `delta`,
`readiness`, and the gate; a language model rewrites `note`/`summary` prose. It must not touch a
number. Even that is optional polish, not a feature, and it costs the offline guarantee. My
recommendation is to skip it entirely and invest the effort in the copy that already exists —
which, judging by `Copy.swift` and the coach's existing lines, is already better written than
what an LLM produces.

---

# BUILD — ranked

Each item: evidence grade, the concrete rule, and where it plugs in.

### 1. Use *reps and load*, not just `feel` — an e1RM-anchored progression signal
**Evidence: MODERATE (APRE mechanism, Mann 2010; Huang 2025 NMA).**

`Coach.recentSets` currently throws away `kg` and `reps`, keeping only `(feel, short)`. That is
the single biggest waste of real measured data in the app. Change the tuple to carry
`(kg, reps, target, feel)` and compute per-set `LoadMath.epley1RM` (already implemented and
currently unused by the coach).

Rule, applied inside the existing per-lift loop in `Coach.read`, before the `feel` logic:
- Best e1RM across a lift's last 8 logged sets, compared to the best from the 8 before that.
- If the recent best is **≥2% above** the prior best AND no grinders → allow the full
  `lift.coachCeiling` step (current behaviour, but now evidence-anchored rather than feel-only).
- If the recent best is **≥3% below** prior best across at least 3 sets → −2.5 kg, note it as a
  measured drop.
- Otherwise hold.
Everything still passes through `LoadMath.snapDelta` and the existing gate `cap`, so the risk
envelope is unchanged. Every number displayed is a number the user lifted.

### 2. Within-session next-set adjustment (mini-APRE)
**Evidence: MODERATE (Mann 2010; the RIR-load literature).**

Today the coach only speaks before the session. APRE's actual mechanism is *within* the session.
Rule, in `WorkoutView`/`SetRowView` at set completion, for main non-backoff lifts only:
- If set 1 comes in **≥2 reps over target** and `feel == .smooth` → offer +2.5 kg on the next set.
- If a set comes in **short of target** and `feel == .grind` → offer −2.5 kg on the next set.
- Offer, never impose. One suggestion per exercise per session, max ±2.5 kg from the prescribed
  weight, and it never edits the training max.
This is the highest-value adaptive feature in the report and it needs no new sensor, no network,
and no new data capture.

### 3. Keep the readiness check exactly as designed; do not sensorise it
**Evidence: MODERATE (Saw 2016), with the Jeffries 2020 caveat.**

No new build. The recommendation is explicitly to *not* replace or augment `ReadinessCheck` with
HRV. Optional low-risk addition: HealthKit **sleep duration** may increment the existing `drag`
counter by at most 1 when < 6 h, and only if the user has not answered the sleep question. Nothing
new is displayed as a number.

### 4. RIR calibration feedback — teach the user to rate accurately
**Evidence: MODERATE, and this is the rare case where the evidence supports a *feature* rather
than just a rule.** Halperin et al. (2022) and Hackett et al.: prior familiarisation with maximal
effort **improves subsequent RIR accuracy** — it is a trainable skill, and accuracy is better at
3–5 reps than at 8+.

Rule: on test weeks (the coach already has `m.isTest`), ask for a predicted rep count before the
top set, then show predicted vs actual afterwards, and track the running bias. Display the bias
only as a plain measured count ("you have finished 1.4 reps past where you called it, over 9
calls"). This makes every downstream `feel` reading more informative, and it is honest because
the number is literally counted.

### 5. Per-lift, per-user step size derived from that lift's own realised history
**Evidence: WEAK — but low-risk and self-limiting.**

`lift.coachCeiling` is a fixed constant per lift (+2.5 bench/press, +5 squat/front/dead). After
enough data, shrink toward that lift's own observed successful-step rate: if the last three
+ceiling steps for a lift were followed by grinders or missed reps, cap that lift's ceiling at
+2.5 until a clean block passes. Strictly conservative — it can only reduce, never inflate. Label
the evidence honestly in any "why" copy: this is a heuristic, not a published rule.

### 6. A "why" disclosure for every coach number
**Evidence: N/A — this is an integrity feature, and it is what makes items 1–5 defensible.**

Tapping a `LiftAdvice` shows the inputs that produced it: sets counted, grinders counted, drag
value, gate applied, e1RM comparison. `CoachRead.source` already exists as a field for this.
Deterministic output means this panel is always exactly true — which no LLM version could be.

---

# DO NOT BUILD

1. **Camera / Vision / ARKit bar velocity.** Renner 2024: two of three tested apps lost validity
   and missed 52 and 175 of 589 reps; the one that worked needed a tripod at 3 m lateral with
   reflective markers on the bar. Silent rep-misses feeding an autoregulation rule is the worst
   available failure mode.
2. **CoreMotion body/pocket/wrist velocity.** Zero validation studies. Double-integration drift.
   The phone is not on the bar. Any m/s figure would be invented.
3. **Velocity-loss volume caps and load–velocity daily 1RM.** Even with a perfect linear
   transducer, Jukic 2023 finds VL threshold does not change strength gains, and Thompson 2024
   finds LV 1RM prediction errors of ~2–4 kg (bench) and ~5–10 kg (squat) — wider than the
   coach's entire adjustment ladder.
4. **HRV-driven load adjustment from HealthKit.** No evidence linking HRV to strength performance
   or strength adaptation; the questionnaire outperforms objective markers (Saw 2016).
5. **ACWR, any training-stress-balance gauge, any injury-risk score.** Lolli 2019, Impellizzeri
   2020/2021 — "time to dismiss ACWR and its underlying theory". Keep the honest raw 7-day/28-day
   session counts already in `LoadRead`.
6. **A fitted fitness-fatigue / impulse-response "form" curve.** Hellard 2006: parameters are
   ill-conditioned even with far more data than 60 sessions of one user.
7. **An LLM that generates or adjusts programming, prescribes load, or produces any number.**
   No outcome evidence exists (§7). The published quality ratings are *moderate at best*, with
   near-zero inter-rater agreement, and the models' documented signature failure is refusing to
   specify intensity. It would also break the app's stated offline guarantee and make the coach
   unauditable.
8. **A numeric 0–10 RPE slider replacing the 4-state `feel`.** With ±1–2 reps of RIR error in
   trained lifters and ±4–5 in novices, a finer scale is false precision on a noisy signal.
9. **A displayed "predicted 1RM".** Epley on a working set is fine as an *internal* trend signal
   (item 1) but should not be shown as a kg figure the user might treat as measured.

---

## Where this lands

Everything in the BUILD list runs on data Chassis already collects, changes no risk parameter,
adds no network, and keeps the coach deterministic and auditable. The honest framing for Ramon:
the "AI" upgrade that survives scrutiny is a better-instrumented feedback loop — APRE within the
session, e1RM trend between sessions, and a calibration drill that makes the athlete's own
ratings more accurate over time. There is no credible evidence that an LLM would do this better,
and there is direct evidence that current models are worse at exactly the part that matters.
