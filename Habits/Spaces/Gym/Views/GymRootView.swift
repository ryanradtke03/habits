import SwiftUI

/// The Gym space's first screen: History and Library, switched by a floating tab bar.
struct GymRootView: View {
    @AppStorage(GymTab.storageKey) private var selection = GymTab.initial

    @Environment(GymStore.self) private var store
    @Environment(\.openRoute) private var openRoute

    @State private var sheet: GymSheet?
    /// The unfinished workout the user must resume or finish before starting another.
    @State private var unfinishedSession: Session?
    @State private var finishFailed = false

    var body: some View {
        // The system `TabView` keeps each tab's scroll position and works with the large title
        // (two scroll views in a `ZStack` hide it). Its own bar is replaced by `GymTabBar`.
        TabView(selection: $selection) {
            ForEach(GymTab.allCases) { tab in
                Tab(value: tab) {
                    content(for: tab)
                        .background(Color.ds.bg)
                        .toolbarVisibility(.hidden, for: .tabBar)
                }
            }
        }
        .safeAreaBar(edge: .bottom) {
            HStack(spacing: Spacing.md) {
                GymTabBar(selection: $selection)
                newWorkoutButton
            }
            .padding(.bottom, Spacing.sm)
        }
        .navigationTitle("Gym")
        .sheet(item: $sheet) { sheet in
            GymPlaceholderSheet(sheet: sheet)
        }
        .alert("Couldn't finish the workout", isPresented: $finishFailed) {
        } message: {
            Text("Nothing was lost. Try again.")
        }
    }

    private var newWorkoutButton: some View {
        TintedButton(systemImage: "plus", accessibilityLabel: "New workout", action: startWorkout)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .accessibilityShowsLargeContentViewer {
                Label("New workout", systemImage: "plus")
            }
            .confirmationDialog(
                "Workout in progress",
                isPresented: Binding(
                    get: { unfinishedSession != nil },
                    set: { if !$0 { unfinishedSession = nil } }
                ),
                titleVisibility: .visible,
                presenting: unfinishedSession
            ) { session in
                Button("Resume workout") { openRoute(.gymSession(session.uuid)) }
                Button("Finish workout") { finishThenStart(session) }
                Button("Cancel", role: .cancel) {}
            } message: { session in
                Text("Resume or finish \(session.title) before starting a new workout.")
            }
    }

    /// Opens the new workout sheet, unless a workout is unfinished: then it asks what to do first.
    private func startWorkout() {
        if let session = try? store.inProgressSession() {
            unfinishedSession = session
        } else {
            sheet = .newWorkout
        }
    }

    private func finishThenStart(_ session: Session) {
        do {
            try store.finish(session)
            sheet = .newWorkout
        } catch {
            finishFailed = true
        }
    }

    @ViewBuilder
    private func content(for tab: GymTab) -> some View {
        switch tab {
        case .history: GymHistoryView(onStartWorkout: startWorkout)
        case .library: GymLibraryView { sheet = .createTemplate }
        }
    }
}

#Preview(traits: .sampleData) {
    NavigationStack {
        GymRootView()
            .spaceTheme(.gym)
    }
    .preferredColorScheme(.dark)
}
