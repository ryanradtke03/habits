import SwiftUI
import UniformTypeIdentifiers

/// App-wide settings, opened from the gear on Home. Every change saves at once and applies
/// without a restart.
struct SettingsView: View {
    static let repositoryURL = URL(string: "https://github.com/ryanradtke03/habits")

    @AppStorage(AppSettings.weightStepKey) private var weightStep = AppSettings.defaultWeightStep
    @AppStorage(AppSettings.weekStartKey) private var weekStart = WeekStart.followPhone
    @AppStorage(AppSettings.hapticsKey) private var haptics = true
    @AppStorage(AppSettings.lastBackupKey) private var lastBackupSeconds = 0.0

    @Environment(GymStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var exportFailed = false
    @State private var isImporting = false
    /// The backup picked to import, shown in a preview until the user chooses Merge or Replace all.
    @State private var pendingImport: PendingImport?
    /// Why the picked file can't be imported.
    @State private var importError: BackupError?
    @State private var importSummary: ImportSummary?
    @State private var importFailed = false
    /// The import just written, shown once the preview has closed: an alert can't open over a sheet
    /// that is closing.
    @State private var finishedImport: ImportSummary??
    private let buildInfo = BuildInfo.current()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.section) {
                    workout
                    feedback
                    data
                    about
                }
                .padding(Spacing.lg)
            }
            .background(Color.ds.bg)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url): read(url)
            case .failure: importError = .unreadable
            }
        }
        .sheet(item: $pendingImport) {
            switch finishedImport {
            case .some(.some(let summary)): importSummary = summary
            case .some(.none): importFailed = true
            case .none: break
            }
            finishedImport = nil
        } content: { pending in
            ImportPreviewSheet(backup: pending.backup, fileName: pending.fileName) { mode in
                finishImport(pending.backup, mode: mode)
            }
        }
        .alert(
            "Can't import this file",
            isPresented: Binding(get: { importError != nil }, set: { if !$0 { importError = nil } }),
            presenting: importError
        ) { _ in
        } message: { error in
            Text(error.message)
        }
        .alert(
            "Import finished",
            isPresented: Binding(get: { importSummary != nil }, set: { if !$0 { importSummary = nil } }),
            presenting: importSummary
        ) { _ in
        } message: { summary in
            Text(summary.message)
        }
        .alert("Couldn't import", isPresented: $importFailed) {
        } message: {
            Text("Nothing was changed. Your data is as it was.")
        }
        .alert("Couldn't export", isPresented: $exportFailed) {
        } message: {
            Text("Nothing was saved. Try again.")
        }
        .accessibilityIdentifier("settings")
    }

    private func startImport() {
        #if DEBUG
            // UI tests can't drive the Files picker, so they import the newest file in Documents.
            if DebugFlags.importFromDocuments, let url = BackupFile.newest() {
                read(url)
                return
            }
        #endif
        isImporting = true
    }

    /// Reads and checks the picked file. Nothing is written until the user chooses in the preview.
    private func read(_ url: URL) {
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            pendingImport = PendingImport(backup: try GymBackup.decode(data), fileName: url.lastPathComponent)
        } catch let error as BackupError {
            importError = error
        } catch {
            importError = .unreadable
        }
    }

    /// Writes the backup in one transaction and says what changed. Replace also restores the
    /// backup's settings.
    private func finishImport(_ backup: GymBackup, mode: ImportMode) {
        do {
            let summary = try store.importBackup(backup, mode: mode)
            if mode == .replace { backup.settings.apply() }
            finishedImport = .some(summary)
        } catch {
            finishedImport = .some(nil)
        }
        pendingImport = nil
    }

    /// Writes the backup to Documents and opens the share sheet. "Last backup" changes only once
    /// the file has been shared or saved.
    private func export() {
        do {
            let url = try BackupFile.write(try store.backup())
            ShareSheet.present(url) { completed in
                if completed { lastBackupSeconds = Date.now.timeIntervalSince1970 }
            }
        } catch {
            exportFailed = true
        }
    }

    private var workout: some View {
        GroupedSection("Workout", footer: "How far − and + move a weight while logging.") {
            pickerRow("Weight step", value: WeightText.pounds(weightStep)) {
                Picker("Weight step", selection: $weightStep) {
                    ForEach(AppSettings.weightSteps, id: \.self) { step in
                        Text(WeightText.pounds(step)).tag(step)
                    }
                }
                .labelsHidden()
                .accessibilityIdentifier("settings-weight-step")
            }
            pickerRow("Week starts on", value: weekStart.title) {
                Picker("Week starts on", selection: $weekStart) {
                    ForEach(WeekStart.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .labelsHidden()
                .accessibilityIdentifier("settings-week-start")
            }
        }
        .pickerStyle(.menu)
    }

    /// A row with a menu picker. At the largest text sizes the choice goes under its title, in a
    /// label that wraps instead of being cut off.
    @ViewBuilder
    private func pickerRow(
        _ title: String, value: String, @ViewBuilder picker: () -> some View
    ) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(title)
                    .font(Font.ds.body)
                    .foregroundStyle(Color.ds.text)
                    .accessibilityHidden(true)
                Menu {
                    picker().pickerStyle(.inline)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                        Text(value)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(Font.ds.footnote)
                    }
                    .font(Font.ds.body)
                    .foregroundStyle(Color.ds.primary)
                    .multilineTextAlignment(.leading)
                }
                .accessibilityLabel(title)
                .accessibilityValue(value)
            }
            .padding(.horizontal, Spacing.xl)
            .padding(.vertical, Spacing.md)
            .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget, alignment: .leading)
        } else {
            ListRow(title, accessory: picker)
        }
    }

    private var feedback: some View {
        GroupedSection("Feedback") {
            ListRow("Haptics") {
                Toggle("Haptics", isOn: $haptics)
                    .labelsHidden()
                    .tint(Color.ds.primary)
                    .accessibilityIdentifier("settings-haptics")
            }
        }
    }

    private var data: some View {
        let lastBackup = BackupReminder.date(fromStored: lastBackupSeconds)
        return GroupedSection(
            "Data",
            footer: "Backups saved in the app are deleted with it. Save them to iCloud Drive or a computer."
        ) {
            if BackupReminder.isDue(lastBackup: lastBackup) {
                ListRow(
                    lastBackup == nil ? "No backup yet" : "Time for a backup",
                    subtitle: lastBackup == nil
                        ? "Your workouts are only on this phone."
                        : "Your last backup is over 14 days old.",
                    icon: "exclamationmark.triangle"
                )
                .accessibilityIdentifier("settings-backup-reminder")
            }
            ListRow("Export backup", icon: "square.and.arrow.up", action: export)
            ListRow("Import backup", icon: "square.and.arrow.down", action: startImport)
            ListRow(
                "Last backup",
                value: lastBackup?.formatted(date: .abbreviated, time: .shortened) ?? "Never"
            )
        }
    }

    private var about: some View {
        GroupedSection("About") {
            ListRow("Version", value: BuildInfo.version())
            ListRow("Built", value: buildInfo.builtAt.formatted(date: .abbreviated, time: .shortened))
            ListRow("Install expires", value: buildInfo.expiresAt.formatted(date: .abbreviated, time: .shortened))
            if let url = Self.repositoryURL {
                ListRow("Source on GitHub", icon: "link", showsChevron: true) { openURL(url) }
            }
        }
    }
}

/// A backup file read and checked, waiting for the user to choose how to import it.
private struct PendingImport: Identifiable {
    let id = UUID()
    let backup: GymBackup
    let fileName: String
}

#Preview(traits: .sampleData) {
    SettingsView()
        .preferredColorScheme(.dark)
}
