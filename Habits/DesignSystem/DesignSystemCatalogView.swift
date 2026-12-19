#if DEBUG
    import SwiftUI

    /// Every design token and shared component on one screen, for checking them on device.
    /// Debug builds only; opened from the Debug menu.
    ///
    /// Everything here reads the live tokens, so changing a base color in the asset catalog
    /// changes this screen too.
    struct DesignSystemCatalogView: View {
        @State private var space: CatalogSpace = .gym

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.section) {
                    Picker("Space theme", selection: $space) {
                        ForEach(CatalogSpace.allCases) { Text($0.name).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    CatalogColors()
                    CatalogTypography()
                    CatalogSpacing()
                    CatalogMotionAndHaptics()
                    CatalogContentComponents()
                    CatalogButtons()
                    CatalogStepper()
                    CatalogSwipe()
                    CatalogNoteField()
                    CatalogTextFieldRow()
                    CatalogSearchBar()
                    CatalogSheet()
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.bottom, Spacing.section)
            }
            .background(Color.ds.bg)
            .foregroundStyle(Color.ds.text)
            .navigationTitle("Design catalog")
            .spaceTheme(space.theme)
            .animation(Motion.standard.animation, value: space)
        }
    }

    /// The space themes the catalog can preview.
    private enum CatalogSpace: String, CaseIterable, Identifiable {
        case gym, food, daily

        var id: Self { self }
        var name: String { rawValue.capitalized }
        var theme: SpaceTheme {
            switch self {
            case .gym: .gym
            case .food: .food
            case .daily: .daily
            }
        }
    }

    // MARK: - Colors

    private struct CatalogColors: View {
        private let neutrals: [(String, Color)] = [
            ("bg", Color.ds.bg), ("surface", Color.ds.surface), ("text", Color.ds.text),
            ("textSecondary", Color.ds.textSecondary), ("separator", Color.ds.separator),
            ("fill", Color.ds.fill), ("fillStrong", Color.ds.fillStrong), ("destructive", Color.ds.destructive),
            ("destructiveFill", Color.ds.destructiveFill),
        ]
        private let spaceColors: [(String, SpaceColor)] = [
            ("primary", Color.ds.primary), ("accent", Color.ds.accent),
            ("primaryFill", Color.ds.primaryFill), ("accentFill", Color.ds.accentFill),
        ]

        var body: some View {
            GroupedSection("Colors · neutrals") {
                ForEach(neutrals, id: \.0) { name, color in
                    ListRow(name) { Swatch(style: color) }
                }
            }
            GroupedSection("Colors · current space", footer: "Switch the space above to see each theme.") {
                ForEach(spaceColors, id: \.0) { name, color in
                    ListRow(name) { Swatch(style: color) }
                }
            }
        }
    }

    private struct Swatch<S: ShapeStyle>: View {
        let style: S

        var body: some View {
            RoundedRectangle(cornerRadius: Radius.control)
                .fill(style)
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.control).strokeBorder(Color.ds.separator)
                }
                .frame(width: Spacing.minTapTarget * 2, height: Spacing.minTapTarget * 0.75)
                .accessibilityHidden(true)
        }
    }

    // MARK: - Typography

    private struct CatalogTypography: View {
        var body: some View {
            GroupedSection("Typography", footer: "Numbers use .monospacedDigit().") {
                ForEach(Font.ds.all, id: \.name) { style in
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text("The quick brown fox").font(style.font)
                        Text(style.name).font(Font.ds.caption).foregroundStyle(Color.ds.textSecondary)
                    }
                    .padding(.horizontal, Spacing.xl)
                    .padding(.vertical, Spacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                Text("01:23:45 · 12 × 102.5")
                    .font(Font.ds.headline.monospacedDigit())
                    .padding(.horizontal, Spacing.xl)
                    .padding(.vertical, Spacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: - Spacing and radius

    private struct CatalogSpacing: View {
        var body: some View {
            GroupedSection("Spacing") {
                ForEach(Spacing.all, id: \.name) { token in
                    ListRow(token.name, value: "\(Int(token.value))") {
                        Rectangle()
                            .fill(Color.ds.primary)
                            .frame(width: token.value, height: Spacing.lg)
                            .accessibilityHidden(true)
                    }
                }
            }
            GroupedSection(
                "Radius",
                footer: "The inner shape is concentric: section radius minus \(Int(Spacing.lg)) pt padding."
            ) {
                HStack(spacing: Spacing.lg) {
                    ForEach(Radius.all, id: \.name) { token in
                        RadiusSample(name: token.name, shape: RoundedRectangle(cornerRadius: token.value))
                    }
                    RadiusSample(name: "pill", shape: Radius.pill)
                }
                .padding(Spacing.xl)

                RoundedRectangle(cornerRadius: Radius.concentric(in: Radius.section, padding: Spacing.lg))
                    .fill(Color.ds.primaryFill)
                    .frame(height: Spacing.minTapTarget)
                    .padding(Spacing.lg)
                    .background(Color.ds.fillStrong, in: .rect(cornerRadius: Radius.section))
                    .padding(Spacing.xl)
            }
        }
    }

    private struct RadiusSample<S: Shape>: View {
        let name: String
        let shape: S

        var body: some View {
            VStack(spacing: Spacing.xs) {
                shape.fill(Color.ds.fillStrong).frame(height: Spacing.minTapTarget * 1.5)
                Text(name).font(Font.ds.caption).foregroundStyle(Color.ds.textSecondary)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Motion and haptics

    private struct CatalogMotionAndHaptics: View {
        @State private var moved: [Motion: Bool] = [:]
        @State private var haptics: [Haptic: Int] = [:]
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            GroupedSection("Motion", footer: "With Reduce Motion on, every preset is a short fade.") {
                ForEach(Motion.allCases, id: \.self) { motion in
                    ListRow(
                        String(describing: motion),
                        action: { move(motion) },
                        accessory: {
                            Circle()
                                .fill(Color.ds.accent)
                                .frame(width: Spacing.lg, height: Spacing.lg)
                                .frame(
                                    width: Spacing.minTapTarget * 2,
                                    alignment: moved[motion] == true ? .trailing : .leading
                                )
                                .accessibilityHidden(true)
                        }
                    )
                }
            }
            GroupedSection("Haptics") {
                ForEach(Haptic.allCases, id: \.self) { haptic in
                    ListRow(String(describing: haptic), icon: "hand.tap", action: { haptics[haptic, default: 0] += 1 })
                        .dsHaptic(haptic, trigger: haptics[haptic, default: 0])
                }
            }
        }

        private func move(_ motion: Motion) {
            withMotion(motion, reduceMotion: reduceMotion) { moved[motion] = !(moved[motion] ?? false) }
        }
    }

    // MARK: - Components

    private struct CatalogContentComponents: View {
        var body: some View {
            GroupedSection("ListRow", footer: "GroupedSection with a SectionHeader, separators and a footer.") {
                Button("Edit") {}.foregroundStyle(Color.ds.primary)
            } content: {
                ListRow("Title only")
                ListRow("With subtitle", subtitle: "Row subtitle", icon: "dumbbell.fill")
                ListRow("With value", icon: "scalemass.fill", value: "185 lb", showsChevron: true) {}
                ListRow("With accessory") {
                    Toggle("With accessory", isOn: .constant(true)).labelsHidden()
                }
            }
            GroupedSection("EmptyState") {
                EmptyState(
                    "No workouts yet",
                    systemImage: "dumbbell",
                    message: "Start one from a template to see it here.",
                    actionTitle: "Start workout",
                    action: {}
                )
                .padding(.vertical, Spacing.lg)
            }
        }
    }

    private struct CatalogButtons: View {
        var body: some View {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                SectionHeader("Buttons")
                VStack(spacing: Spacing.lg) {
                    HStack(spacing: Spacing.md) {
                        GlassIconButton("xmark", accessibilityLabel: "Close") {}
                        GlassIconButton("ellipsis", accessibilityLabel: "More") {}
                        Spacer()
                        TintedButton(systemImage: "plus", accessibilityLabel: "Add") {}
                    }
                    TintedButton("Finish", systemImage: "checkmark") {}
                    HStack(spacing: Spacing.md) {
                        PillButton("Add Set", systemImage: "plus") {}
                        PillButton("Resume", systemImage: "play.fill", role: .accent) {}
                    }
                    PillButton("Disabled") {}.disabled(true)
                }
                .padding(Spacing.xl)
                .frame(maxWidth: .infinity)
                .background {
                    // Glass needs something behind it to show; this backdrop is catalog-only.
                    LinearGradient(
                        colors: [Color.ds.primaryFill.color(in: .gym), Color.ds.accentFill.color(in: .gym)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                .clipShape(.rect(cornerRadius: Radius.section))
                Text("Glass is for the navigation layer only; one tinted action per screen.")
                    .font(Font.ds.footnote.weight(.regular))
                    .foregroundStyle(Color.ds.textSecondary)
                    .padding(.horizontal, Spacing.xl)
            }
        }
    }

    /// Shown on tap, because the bar opens the keyboard when it appears.
    private struct CatalogSearchBar: View {
        @State private var text = ""
        @State private var isShown = false
        @FocusState private var isFocused: Bool

        var body: some View {
            if isShown {
                SearchBar("Search examples", text: $text, isFocused: $isFocused) { isShown = false }
            } else {
                GroupedSection("SearchBar") {
                    ListRow("Show the search bar", icon: "magnifyingglass") { isShown = true }
                }
            }
        }
    }

    private struct CatalogTextFieldRow: View {
        @State private var text = ""

        var body: some View {
            GroupedSection("TextFieldRow", error: text.isEmpty ? nil : "An error replaces the footer") {
                TextFieldRow("Example title", prompt: "CHEST and TRI", text: $text)
                    .needsFixing(!text.isEmpty)
            }
        }
    }

    private struct CatalogNoteField: View {
        @State private var note = ""

        var body: some View {
            GroupedSection("NoteField") {
                NoteField("Workout note", text: $note)
                    .padding(Spacing.lg)
            }
        }
    }

    private struct CatalogStepper: View {
        @State private var reps = 8
        @State private var weight = 62.5
        @State private var typedWeight: Double?

        var body: some View {
            GroupedSection("ValueStepper") {
                ListRow("Reps") { ValueStepper("Reps", value: $reps) }
                ListRow("Weight") { ValueStepper("Weight", value: $weight) }
                ListRow("Typed") {
                    NumberEntryStepper("Typed weight", value: $typedWeight, step: 2.5, range: 0...1000)
                }
            }
        }
    }

    private struct CatalogSwipe: View {
        @State private var rows = ["Bench Press", "Cable Fly", "Dips"]
        @State private var openRow: String?

        var body: some View {
            GroupedSection("SwipeToRemove", footer: "Swipe a row left.") {
                ForEach(rows, id: \.self) { row in
                    ListRow(row).swipeToRemove(row, id: row, openRow: $openRow) { rows.removeAll { $0 == row } }
                }
            }
        }
    }

    private struct CatalogSheet: View {
        @State private var isPresented = false

        var body: some View {
            GroupedSection("SheetScaffold", footer: "Once something changes, closing the sheet asks first.") {
                ListRow("Open a sheet", showsChevron: true) { isPresented = true }
            }
            .sheet(isPresented: $isPresented) { CatalogSheetContent() }
        }
    }

    private struct CatalogSheetContent: View {
        @State private var hasChanges = false

        var body: some View {
            SheetScaffold("Example sheet", hasChanges: hasChanges) {
                ScrollView {
                    GroupedSection {
                        ListRow("Unsaved change") {
                            Toggle("Unsaved change", isOn: $hasChanges).labelsHidden()
                        }
                    }
                    .padding(Spacing.lg)
                }
            }
            .presentationDetents([.medium, .large])
        }
    }

    #Preview {
        NavigationStack {
            DesignSystemCatalogView()
        }
        .preferredColorScheme(.dark)
    }

    #Preview("Accessibility 5") {
        NavigationStack {
            DesignSystemCatalogView()
        }
        .dynamicTypeSize(.accessibility5)
        .preferredColorScheme(.dark)
    }
#endif
