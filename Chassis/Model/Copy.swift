//  Copy.swift — Chassis
//  Every string the app says that is not attached to a data structure.
//  The voice is the product. Do not rewrite these when building UI.

import Foundation

public struct CopyPair: Hashable, Sendable, Identifiable {
    public let title: String
    public let body: String
    public var id: String { title }
}

public enum Copy {

    /// How the programme is run. Bold lead-in, then the rest.
    public static let howToRun: [CopyPair] = [
        CopyPair(title: "Sessions A–E, in order, whenever you train.",
                 body: "There are no weekdays in this program. Do five a week if you can, four if life happens — the order is what matters, not the calendar."),
        CopyPair(title: "Session B is the light one.",
                 body: "Use it to break up two hard sessions, or on a day you would otherwise skip. Never run A, C and D on consecutive days."),
        CopyPair(title: "Inside a block the percentage climbs, the sets hold.",
                 body: "You make no decisions — you hit what’s written."),
        CopyPair(title: "Miss reps twice on a lift in one block",
                 body: "→ cut that max 5% and carry on. Nothing is salvaged by grinding."),
        CopyPair(title: "Accessories run on double progression.",
                 body: "Same weight until you hit the top of the range on every set, then add the smallest jump you have."),
        CopyPair(title: "Weeks 4 and 8 are lighter, week 11 tapers, week 12 is the test.",
                 body: "The taper halves the sets and gives back none of the weight. Work each heavy lift up to a triple, and those numbers start your next cycle."),
        CopyPair(title: "Conditioning sits beside the session, never inside it.",
                 body: "Two easy aerobic pieces on empty days, and the intervals only ever after session B. Nothing hard goes in the twenty-four hours before A, C or D — that is where the interference is, and it is the one rule worth being rigid about."),
        CopyPair(title: "A short session beats a skipped one.",
                 body: "Main lifts, then leave — the accessories are the part you are allowed to lose.")
    ]

    /// What was cut from the programme, and why.
    public static let cuts: [CopyPair] = [
        CopyPair(title: "Ab wheel, hanging leg raises, crunches",
                 body: "Heavy squats, deadlifts and one-sided carries load the trunk harder than any isolated flexion drill. Direct ab work is the first thing that should go when time is short."),
        CopyPair(title: "Face pulls",
                 body: "The rowing and chin volume already trains that tissue under real load. The prehab case for a light rear-delt drill is thin, and it costs you ten minutes a week."),
        CopyPair(title: "Back extensions and good mornings",
                 body: "Same hinge pattern as the Romanian deadlift, at a fraction of the load. Redundant — the RDL does it better."),
        CopyPair(title: "Isolation arm work",
                 body: "Nothing in a base block should be there for its own sake. Chins, rows and dips build arms as a side effect."),
        CopyPair(title: "Half the incline pressing",
                 body: "Four sets became two. Pressing was the largest pattern in the week and the least useful one for a judoka, whose upper body is measured in what it can pull. The ratio now runs the right way round."),
        CopyPair(title: "Kept instead",
                 body: "Loaded carries (trunk and grip under real weight), towel pull-ups (the grip fails before the back does, which is the discriminator between elite and everyone else), split squats (the weaker leg has nowhere to hide) and the neck harness — ten minutes a week of insurance against being thrown again.")
    ]

    public enum Footer {
        public static let train = "Log the feel of every main set — the sensei reads it."
        public static let forge = "armour is earned, never bought"
        public static let path  = "counted from your logged sets · estimated 1RM uses Epley"
    }

    public enum Empty {
        public static let noMaxes = "Enter one honest set per lift. Everything else is worked out from it."
        public static let noLog   = "Nothing logged yet. The first set is the whole trick."
        public static let noPR    = "no estimated 1RM yet"
    }

    public enum Armour {
        /// The rule for the top of the ladder, said once and in the open. The numbers are the
        /// evaluator's own, so this line cannot drift from what is actually asked.
        public static var arc: String {
            "Mythic is the whole arc: \(Int(ArmourEvaluator.arcSealed)) sessions sealed and "
            + "\(Int(ArmourEvaluator.arcStreak)) weeks in a row, on top of the piece’s own ceiling. "
            + "A rest week takes nothing back."
        }
    }
}
