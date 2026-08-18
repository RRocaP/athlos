//  ChassisApp.swift — Chassis · App
//
//  The entry point does three things and nothing else: it owns the single AppStore, it
//  forces the dark appearance the design is built on (architecture.md §6 — light is not
//  supported, and no view branches on colorScheme), and it hands the scene lifecycle to the
//  store so the "no workout is ever lost" guarantee is real rather than aspirational.
//
//  The 400 ms coalescing window in AppStore.scheduleSave is the only delay between a logged
//  set and the file on disk. The moment the scene stops being active, that window is
//  cancelled and the document is written straight through.

import SwiftUI

@main
struct ChassisApp: App {

    @State private var store = ChassisApp.makeStore()

    /// `-uiTestFreshLog`: an in-memory log with training maxes and nothing else, so the UI
    /// tests drive the real logging loop from a known start without touching the disk log.
    private static func makeStore() -> AppStore {
        guard ProcessInfo.processInfo.arguments.contains("-uiTestFreshLog") else { return AppStore() }
        var log = TrainingLog()
        log.maxes[.squat] = TrainingMax(weightKg: 140, reps: 3)
        log.maxes[.front] = TrainingMax(weightKg: 100, reps: 4)
        log.maxes[.bench] = TrainingMax(weightKg: 95,  reps: 5)
        log.maxes[.dead]  = TrainingMax(weightKg: 180, reps: 2)
        log.maxes[.press] = TrainingMax(weightKg: 60,  reps: 6)
        return AppStore(persistence: InMemoryTrainingLogStore(log))
    }
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(CH.accent)          // else the tab bar falls back to iOS blue
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                // Refreshes the one clock-dependent read, so "days since" is right after a
                // night in the background without recomputing anything per frame.
                store.sceneBecameActive()
            case .inactive, .background:
                store.sceneWillResignActive()
            @unknown default:
                store.sceneWillResignActive()
            }
        }
    }
}
