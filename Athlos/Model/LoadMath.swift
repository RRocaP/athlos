//  LoadMath.swift — Chassis
//  Pure arithmetic, ported 1:1 from the web build. No state, no clock, no I/O.

import Foundation

public enum LoadMath {

    /// Round to the 2.5 kg grid every barbell in the programme can actually make.
    public static func roundToPlate(_ kg: Double) -> Double {
        (kg / 2.5).rounded() * 2.5
    }

    /// Epley. A true single must not be inflated, so 1 rep returns the weight.
    public static func epley1RM(kg: Double, reps: Int) -> Double {
        reps <= 1 ? kg : kg * (1 + Double(reps) / 30)
    }

    /// One decimal, trailing zero trimmed. "82.5", "100".
    public static func trim(_ n: Double) -> String {
        let r = (n * 10).rounded() / 10
        return r == r.rounded() ? String(Int(r)) : String(r)
    }

    /// Plate breakdown per side, heaviest first. Empty string when there is nothing to load.
    public static func plates(totalKg: Double) -> String {
        guard totalKg >= barWeightKg else { return "" }
        var perSide = (totalKg - barWeightKg) / 2
        guard perSide > 0 else { return "empty bar" }
        var out: [Double] = []
        for plate in [25.0, 20, 15, 10, 5, 2.5, 1.25] {
            while perSide >= plate - 0.01 {
                out.append(plate)
                perSide = ((perSide - plate) * 100).rounded() / 100
            }
        }
        guard !out.isEmpty else { return "" }
        return out.map(trim).joined(separator: " + ") + " / side"
    }

    /// Warm-up ladder to a working weight. Deduplicated, and never above the work set.
    public static func rampUp(toKg working: Double) -> String {
        guard working > 0 else { return "" }
        let steps: [(Double, Int)] = [(0.45, 5), (0.65, 3), (0.8, 2)]
            .map { (roundToPlate(working * $0.0), $0.1) }
            .filter { $0.0 > barWeightKg && $0.0 < working - 2.5 }
        var unique: [(Double, Int)] = []
        for s in steps where !unique.contains(where: { $0.0 == s.0 }) { unique.append(s) }
        guard !unique.isEmpty else { return "bar × 8, then straight to the work weight" }
        return "bar × 8 · " + unique.map { "\(trim($0.0)) × \($0.1)" }.joined(separator: " · ")
    }

    /// Prescribed rest in seconds. Main lifts follow the session letter; everything else 90 s.
    public static func restSeconds(session: SessionMeta, exercise: Exercise) -> Int {
        guard exercise.kind == .main else { return 90 }
        switch session.letter {
        case .b: return 90
        case .d: return 210
        case .a, .c: return 180
        case .e: return 120
        }
    }

    /// Clamp a coach delta to the 2.5 kg grid and the -7.5 kg floor.
    public static func snapDelta(_ delta: Double) -> Double {
        (max(-7.5, delta) / 2.5).rounded() * 2.5
    }
}
