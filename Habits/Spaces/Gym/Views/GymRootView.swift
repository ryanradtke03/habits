import SwiftUI

/// The Gym space's first screen: History and Library, switched by a floating tab bar.
struct GymRootView: View {
    @AppStorage(GymTab.storageKey) private var selection = GymTab.initial

    @Environment(GymStore.self) private var store
    @Environment(\.openRoute) private var openRoute

    @State private var searchText = ""
    @State private var isSearching = false
    @FocusState private var isSearchFocused: Bool
    @State private var sheet: GymSheet?
    /// The template to offer to start.
    @State private var newTemplate: WorkoutTemplate?
    @State private var createdCount = 0
    /// True from saving a template until its editor is gone. Only then can the app ask to start it.
    @State private var willOfferStart = false
    @State private var isOfferingStart = false
    /// The unfinished workout the user must resume or finish before starting another.
    @State private var unfinishedSession: Session?
    @State private var finishFailed = false
    @State private var startFailed = false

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
            if isSearching {
                SearchBar("Search \(selection.title)", text: $searchText, isFocused: $isSearchFocused) {
                    isSearching = false
                    searchText = ""
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.bottom, Spacing.sm)
            } else {
                HStack(spacing: Spacing.md) {
                    GymTabBar(selection: $selection)
                    newWorkoutButton
                }
                .padding(.bottom, Spacing.sm)
            }
        }
        .navigationTitle("Gym")
        // With results over the list, nothing would scroll the large title away.
        .navigationBarTitleDisplayMode(isSearching ? .inline : .large)
        .environment(\.isSearchingGym, isSearching)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if !isSearching {
                    Button("Search", systemImage: "magnifyingglass") { isSearching = true }
                        .tint(Color.ds.text)
                }
            }
        }
        .sheet(item: $sheet) {
            isOfferingStart = willOfferStart
            willOfferStart = false
        } content: { sheet in
            switch sheet {
            case .newWorkout:
                TemplatePickerSheet(
                    onCreateTemplate: { self.sheet = .createTemplateToStart },
                    onPick: start(from:)
                )
                .zoomTransition(from: GymSheet.newWorkout)
            case .createTemplate:
                TemplateEditorSheet { _ in createdCount += 1 }
            case .createTemplateToStart:
                TemplateEditorSheet { template in
                    createdCount += 1
                    newTemplate = template
                    selection = .library
                    willOfferStart = true
                }
            case .editTemplate(let template):
                TemplateEditorSheet(editing: template)
            }
        }
        .alert("Start this workout now?", isPresented: $isOfferingStart, presenting: newTemplate) { template in
            Button("Start") { begin(template) }
            Button("Not now", role: .cancel) {}
        } message: { template in
            Text("\(template.title) is saved in your Library.")
        }
        .alert("Couldn't start the workout", isPresented: $startFailed) {
        } message: {
            Text("Nothing was changed. Try again.")
        }
        .alert("Couldn't finish the workout", isPresented: $finishFailed) {
        } message: {
            Text("Nothing was lost. Try again.")
        }
    }

    private var search: GymSearch? { GymSearch(searchText) }

    private var newWorkoutButton: some View {
        TintedButton(systemImage: "plus", accessibilityLabel: "New workout", action: startWorkout)
            .zoomSource(GymSheet.newWorkout)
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
                Button("Resume workout") { open(session) }
                Button("Finish workout") { finishThenStart(session) }
                Button("Cancel", role: .cancel) {}
            } message: { session in
                Text("Resume or finish \(session.title) before starting a new workout.")
            }
    }

    private func open(_ session: Session) {
        isSearchFocused = false
        openRoute(.gymSession(session.uuid))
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

    /// Closes the picker and opens a new workout copied from `template`.
    private func start(from template: WorkoutTemplate) {
        // A second tap while the sheet is closing must not start anything.
        guard sheet == .newWorkout else { return }
        sheet = nil
        begin(template)
    }

    /// Opens a new workout copied from `template`.
    private func begin(_ template: WorkoutTemplate) {
        do {
            let session = try store.startSession(from: template)
            open(session)
        } catch GymStoreError.workoutInProgress {
            // One workout at a time (10.5): ask to resume or finish the one in progress first.
            unfinishedSession = try? store.inProgressSession()
        } catch {
            startFailed = true
        }
    }

    @ViewBuilder
    private func content(for tab: GymTab) -> some View {
        switch tab {
        case .history:
            GymHistoryView(search: search, onOpen: open, onStartWorkout: startWorkout)
        case .library:
            GymLibraryView(search: search, createdCount: createdCount) { template in
                isSearchFocused = false
                sheet = .editTemplate(template)
            } onCreateTemplate: {
                sheet = .createTemplate
            }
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
