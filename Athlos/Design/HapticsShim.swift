import Foundation

// The forge and PR views speak in event verbs; ChassisHaptics speaks in app events.
// One thin mapping rather than renaming call sites in the reveal choreography.
@MainActor
enum Haptics {
    static func arm() { ChassisHaptics.prepare() }
    static func strike() { ChassisHaptics.setLogged() }
    static func forged() { ChassisHaptics.rankUp() }
    static func personalRecord() { ChassisHaptics.rankUp() }
}
