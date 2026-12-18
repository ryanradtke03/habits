import SwiftUI

/// An iOS Settings style group of rows: optional header, rows on a rounded fill with hairline
/// separators between them, and optional footer text.
///
/// Pass `error` when something in the section needs fixing: one line that replaces the footer until
/// it is nil again. VoiceOver reads it out when it appears.
///
/// Separators start at each row's text (`ListRow` reports where that is) and are drawn only
/// between rows, never under the last one.
struct GroupedSection<Content: View, Accessory: View>: View {
    let header: String?
    let footer: String?
    let error: String?
    let headerAccessory: Accessory
    let content: Content

    @Environment(\.displayScale) private var displayScale

    init(
        _ header: String? = nil,
        footer: String? = nil,
        error: String? = nil,
        @ViewBuilder headerAccessory: () -> Accessory,
        @ViewBuilder content: () -> Content
    ) {
        self.header = header
        self.footer = footer
        self.error = error
        self.headerAccessory = headerAccessory()
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            if let header {
                SectionHeader(header) { headerAccessory }
            }

            VStack(spacing: 0) {
                Group(subviews: content) { rows in
                    let lastID = rows.last?.id
                    ForEach(rows) { row in
                        row
                        if row.id != lastID {
                            separator(leading: row.containerValues.dsSeparatorLeading ?? Spacing.xl)
                        }
                    }
                }
            }
            .background(Color.ds.fill)
            .clipShape(.rect(cornerRadius: Radius.section))

            if let error {
                note(Text("\(Image(systemName: "exclamationmark.circle.fill")) \(error)"))
                    .foregroundStyle(Color.ds.destructive)
                    .accessibilityLabel(error)
            } else if let footer {
                note(Text(footer))
                    .foregroundStyle(Color.ds.textSecondary)
            }
        }
        .onChange(of: error) {
            if let error { AccessibilityNotification.Announcement(error).post() }
        }
    }

    private func note(_ text: Text) -> some View {
        text
            .font(Font.ds.footnote.weight(.regular))
            .padding(.horizontal, Spacing.xl)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func separator(leading: CGFloat) -> some View {
        Rectangle()
            .fill(Color.ds.separator)
            .frame(height: 1 / displayScale)
            .padding(.leading, leading)
            .accessibilityHidden(true)
    }
}

extension GroupedSection where Accessory == EmptyView {
    init(
        _ header: String? = nil,
        footer: String? = nil,
        error: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.init(header, footer: footer, error: error, headerAccessory: { EmptyView() }, content: content)
    }
}

private struct GroupedSectionPreview: View {
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.section) {
                GroupedSection("Today", footer: "Sets log to the active workout.") {
                    ListRow("Bench Press", subtitle: "4 sets", icon: "dumbbell.fill", value: "185 lb") {}
                    ListRow("Squat", subtitle: "5 × 5", icon: "figure.strengthtraining.traditional", value: "225 lb") {}
                    ListRow("Deadlift", icon: "scalemass.fill", value: "315 lb", showsChevron: true) {}
                }
                GroupedSection("Settings") {
                    Button("Edit") {}.foregroundStyle(Color.ds.primary)
                } content: {
                    ListRow("Units", value: "Pounds", showsChevron: true) {}
                    ListRow("Rest timer") {
                        Toggle("Rest timer", isOn: .constant(true)).labelsHidden()
                    }
                }
            }
            .padding(.horizontal, Spacing.lg)
        }
        .background(Color.ds.bg)
        .preferredColorScheme(.dark)
    }
}

#Preview {
    GroupedSectionPreview()
}

#Preview("Accessibility 5") {
    GroupedSectionPreview()
        .dynamicTypeSize(.accessibility5)
}

#Preview("Gym theme") {
    GroupedSectionPreview()
        .environment(\.spaceTheme, .gym)
}
