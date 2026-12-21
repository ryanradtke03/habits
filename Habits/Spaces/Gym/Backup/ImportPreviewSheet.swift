import SwiftUI

/// What a backup file holds, shown before anything is written: counts of exercises, templates and
/// workouts, and the two ways to bring them in.
struct ImportPreviewSheet: View {
    let backup: GymBackup
    let fileName: String
    let onImport: (ImportMode) -> Void

    @State private var isConfirmingReplace = false

    var body: some View {
        SheetScaffold("Import backup") {
            ScrollView {
                VStack(spacing: Spacing.section) {
                    GroupedSection(fileName) {
                        ListRow("Exercises", value: "\(backup.exercises.count)")
                        ListRow("Templates", value: "\(backup.templates.count)")
                        ListRow("Workouts", value: "\(backup.sessions.count)")
                        ListRow("Exported", value: backup.exportedAt.formatted(date: .abbreviated, time: .shortened))
                    }
                    .accessibilityIdentifier("import-preview")
                    GroupedSection(footer: "Adds only what this phone doesn't have yet. Nothing else changes.") {
                        ListRow("Merge", icon: "arrow.triangle.merge") { onImport(.merge) }
                    }
                    GroupedSection(footer: "Deletes everything on this phone, then restores this backup.") {
                        ListRow("Replace all", icon: "arrow.counterclockwise") { isConfirmingReplace = true }
                    }
                    .confirmationDialog(
                        "Replace all your data?", isPresented: $isConfirmingReplace, titleVisibility: .visible
                    ) {
                        Button("Replace all", role: .destructive) { onImport(.replace) }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text("Every workout, template and exercise on this phone is deleted first. It can't be undone.")
                    }
                    .dsHaptic(.warning, when: isConfirmingReplace)
                }
                .padding(Spacing.lg)
            }
            .background(Color.ds.bg)
        }
    }
}

/// How an import treats what is already on the phone.
enum ImportMode: Equatable {
    /// Adds the records whose UUID is new; skips the rest.
    case merge
    /// Deletes everything, then adds every record in the backup.
    case replace
}

#Preview {
    ImportPreviewSheet(
        backup: GymBackup(
            exportedAt: .now, settings: .current, exercises: [], templates: [], sessions: []),
        fileName: "habits-backup-2026-12-20.json"
    ) { _ in }
    .preferredColorScheme(.dark)
}
