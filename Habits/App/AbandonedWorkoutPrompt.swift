import SwiftUI

/// Asks "Finish this workout?" about a workout left running for 8 hours, when the app opens or
/// comes back, and when a workout is opened.
struct AbandonedWorkoutPrompt: ViewModifier {
    @Binding var path: [AppRoute]

    @Environment(GymStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase

    @State private var session: Session?
    @State private var saveFailed = false

    func body(content: Content) -> some View {
        content
            .onAppear(perform: check)
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { check() }
            }
            .onChange(of: path) { check() }
            .alert(
                "Finish this workout?",
                isPresented: Binding(get: { session != nil }, set: { if !$0 { session = nil } }),
                presenting: session
            ) { session in
                Button("Finish") { finish(session) }
                if session.setsLogged == 0 {
                    Button("Discard", role: .destructive) { discard(session) }
                }
                Button("Keep going", role: .cancel) { store.keepGoing(with: session) }
            } message: { session in
                Text(Self.message(for: session))
            }
            .dsHaptic(.warning, when: session != nil)
            .alert("Couldn't save that", isPresented: $saveFailed) {
            } message: {
                Text("The workout is still in progress. Try again.")
            }
    }

    /// "PUSH has had no new set for 8 hours. Finishing ends it at its last set, 5:52 PM."
    static func message(for session: Session) -> String {
        guard session.setsLogged > 0 else {
            return "\(session.title) started over 8 hours ago and has no sets. Finish it or discard it."
        }
        let last = session.lastActivityAt.formatted(date: .omitted, time: .shortened)
        return "\(session.title) has had no new set for 8 hours. Finishing ends it at its last set, \(last)."
    }

    private func check() {
        guard session == nil, let abandoned = try? store.abandonedSession() else { return }
        session = abandoned
    }

    private func finish(_ session: Session) {
        do {
            try store.finishAbandoned(session)
        } catch {
            saveFailed = true
        }
    }

    private func discard(_ session: Session) {
        let id = session.uuid
        do {
            try store.discard(session)
            path.removeAll { $0 == .gymSession(id) }
        } catch {
            saveFailed = true
        }
    }
}

extension View {
    /// Asks about a workout left running. Put it on the root, with the navigation path.
    func abandonedWorkoutPrompt(path: Binding<[AppRoute]>) -> some View {
        modifier(AbandonedWorkoutPrompt(path: path))
    }
}
