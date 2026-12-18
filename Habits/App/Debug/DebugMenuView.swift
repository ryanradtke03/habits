#if DEBUG
    import SwiftData
    import SwiftUI

    /// Developer tools: sample data, the design catalog, and a data reset. Debug builds only.
    struct DebugMenuView: View {
        @Environment(GymStore.self) private var store
        @Environment(\.dismiss) private var dismiss

        @State private var seedSampleData = DebugFlags.seedSampleData
        @State private var confirmingReset = false
        @State private var status: String?

        var body: some View {
            NavigationStack {
                Form {
                    Section {
                        Toggle("Seed sample data", isOn: $seedSampleData)
                            .onChange(of: seedSampleData) { _, isOn in
                                DebugFlags.seedSampleData = isOn
                            }
                    } footer: {
                        Text("When on, an empty store is filled with sample workouts at launch and after a reset.")
                    }

                    Section {
                        NavigationLink("Design catalog") {
                            DesignSystemCatalogView()
                        }
                    }

                    Section {
                        Button("Reset data", role: .destructive) {
                            confirmingReset = true
                        }
                    } footer: {
                        if let status {
                            Text(status)
                        }
                    }
                }
                .navigationTitle("Debug")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
                .confirmationDialog(
                    "Delete all gym data?",
                    isPresented: $confirmingReset,
                    titleVisibility: .visible
                ) {
                    Button("Delete everything", role: .destructive, action: resetData)
                } message: {
                    Text(
                        seedSampleData
                            ? "Every workout and template is deleted, then sample data is added."
                            : "Every workout and template is deleted. This cannot be undone."
                    )
                }
            }
        }

        private func resetData() {
            do {
                try store.deleteAllData()
                if seedSampleData {
                    try store.insertSampleData()
                }
                status = seedSampleData ? "Data reset and reseeded." : "Data deleted."
            } catch {
                status = "Reset failed: \(error.localizedDescription)"
            }
        }
    }

    #Preview {
        // swiftlint:disable:next force_try
        let container = try! AppModelContainer.inMemory()
        DebugMenuView()
            .environment(GymStore(context: container.mainContext))
    }
#endif
