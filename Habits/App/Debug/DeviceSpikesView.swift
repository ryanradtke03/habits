#if DEBUG
    import ActivityKit
    import SwiftUI

    /// I6b spike: start, update and end a local Live Activity. Throwaway.
    struct LiveActivitySpikeView: View {
        @State private var activity: Activity<SpikeActivityAttributes>?
        @State private var setsLogged = 0
        @State private var log: [String] = []

        var body: some View {
            Form {
                Section("Status") {
                    LabeledContent(
                        "Live Activities allowed",
                        value: ActivityAuthorizationInfo().areActivitiesEnabled ? "Yes" : "No"
                    )
                    LabeledContent("Activity", value: activity.map { "\($0.activityState)" } ?? "none")
                    LabeledContent("Sets logged", value: "\(setsLogged)")
                }
                Section {
                    Button("Start Live Activity", action: start)
                        .disabled(activity != nil)
                    Button("Log a set (update)", action: update)
                        .disabled(activity == nil)
                    Button("End Live Activity", role: .destructive, action: end)
                        .disabled(activity == nil)
                } footer: {
                    Text(
                        "After starting, lock the phone or go to the Home Screen to see it on the Lock Screen "
                            + "and in the Dynamic Island."
                    )
                }
                if !log.isEmpty {
                    Section("Log") {
                        ForEach(Array(log.enumerated()), id: \.offset) { _, line in
                            Text(line).font(.caption.monospaced())
                        }
                    }
                }
            }
            .navigationTitle("Live Activity spike")
            .onAppear {
                activity = Activity<SpikeActivityAttributes>.activities.first
            }
        }

        private func start() {
            setsLogged = 0
            let attributes = SpikeActivityAttributes(workoutTitle: "CHEST and TRI", startedAt: .now)
            let state = SpikeActivityAttributes.ContentState(setsLogged: 0, lastUpdate: .now)
            do {
                activity = try Activity.request(attributes: attributes, content: .init(state: state, staleDate: nil))
                log.append("started \(activity?.id.prefix(8) ?? "?")")
            } catch {
                log.append("start failed: \(error.localizedDescription)")
            }
        }

        private func update() {
            guard let activity else { return }
            setsLogged += 1
            let state = SpikeActivityAttributes.ContentState(setsLogged: setsLogged, lastUpdate: .now)
            Task {
                await activity.update(.init(state: state, staleDate: nil))
                log.append("updated to \(setsLogged) sets")
            }
        }

        private func end() {
            guard let current = activity else { return }
            Task {
                await current.end(nil, dismissalPolicy: .immediate)
                log.append("ended")
                activity = nil
            }
        }
    }

    /// I6c spike: one Liquid Glass button, with a solid fallback when Reduce Transparency is on.
    struct GlassSpikeView: View {
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @State private var taps = 0

        var body: some View {
            ZStack {
                LinearGradient(colors: [.cyan, .orange, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()
                VStack(spacing: 24) {
                    Button {
                        taps += 1
                    } label: {
                        Label("Glass button", systemImage: "sparkles")
                            .font(.headline)
                            .padding(.horizontal, 24)
                            .frame(minHeight: 52)
                    }
                    .buttonStyle(.plain)
                    .modifier(GlassOrSolid(reduceTransparency: reduceTransparency))

                    VStack(spacing: 6) {
                        Text("Reduce Transparency: \(reduceTransparency ? "ON (solid)" : "off (glass)")")
                        Text("Taps: \(taps)")
                    }
                    .font(.subheadline.bold())
                    .padding(12)
                    .background(.black.opacity(0.6), in: .rect(cornerRadius: 12))
                    .foregroundStyle(.white)
                }
            }
            .navigationTitle("Glass spike")
        }
    }

    /// Glass normally; a solid capsule when the user asked for less transparency.
    private struct GlassOrSolid: ViewModifier {
        let reduceTransparency: Bool

        func body(content: Content) -> some View {
            if reduceTransparency {
                content
                    .foregroundStyle(.white)
                    .background(Color(white: 0.15), in: .capsule)
            } else {
                content
                    .glassEffect(.regular.interactive(), in: .capsule)
            }
        }
    }
#endif
