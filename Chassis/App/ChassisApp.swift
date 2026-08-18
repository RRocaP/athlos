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

    @State private var store = AppStore()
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
