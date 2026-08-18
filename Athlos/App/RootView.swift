//  RootView.swift — Chassis · App
//
//  Three tabs, in the order of architecture.md §5: Train, Forge, Path. Train is the default
//  and its root *is* today's session — he lands on it with zero navigation.
//
//  Each tab owns its own NavigationStack. That is not decoration: PathView declares a
//  `navigationDestination(for: Lift.self)` for the per-lift history, and without a stack
//  around it the push is dead and the title never renders. TrainView carries its own stack
//  (it pushes the workout), so only Forge and Path are wrapped here.

import SwiftUI

/// Which tab is on screen. A TabView keeps every tab's content alive, so a `fullScreenCover`
/// declared inside an unselected tab will happily present itself over whatever the athlete is
/// actually looking at. The reveal queue is presented from two places, and both read this to
/// stay mutually exclusive.
struct ActiveTabKey: EnvironmentKey {
    static let defaultValue: RootView.Tab = .train
}

extension EnvironmentValues {
    var activeTab: RootView.Tab {
        get { self[ActiveTabKey.self] }
        set { self[ActiveTabKey.self] = newValue }
    }
}

struct RootView: View {

    /// `-startTab train|forge|path` lets a screenshot harness open any tab deterministically.
    /// Reading it once at init keeps it out of the render path.
    @State private var tab: Tab = {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-startTab"), i + 1 < args.count,
              let requested = Tab(rawValue: args[i + 1]) else { return .train }
        return requested
    }()

    enum Tab: String, Hashable { case train, forge, path }

    var body: some View {
        TabView(selection: $tab) {
            TrainView()
                .tabItem {
                    Label("Train", systemImage: "figure.strengthtraining.traditional")
                }
                .tag(Tab.train)

            NavigationStack {
                ForgeView()
            }
            .tabItem { Label("Armour", systemImage: "shield.lefthalf.filled") }
            .tag(Tab.forge)

            NavigationStack {
                PathView()
            }
            .tabItem { Label("Path", systemImage: "chart.line.uptrend.xyaxis") }
            .tag(Tab.path)
        }
        .environment(\.activeTab, tab)
    }
}
