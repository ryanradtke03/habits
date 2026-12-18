import SwiftUI

/// The label above a grouped section, lined up with the text of the rows below it.
///
/// `GroupedSection` places it `Spacing.sm` above the section. An optional trailing accessory
/// (a small button, a count) sits on the same baseline.
struct SectionHeader<Accessory: View>: View {
    let title: String
    let accessory: Accessory

    init(_ title: String, @ViewBuilder accessory: () -> Accessory) {
        self.title = title
        self.accessory = accessory()
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.sm) {
            Text(title)
                .font(Font.ds.footnote)
                .foregroundStyle(Color.ds.textSecondary)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
            accessory
                .font(Font.ds.footnote)
        }
        .padding(.horizontal, Spacing.xl)
    }
}

extension SectionHeader where Accessory == EmptyView {
    init(_ title: String) {
        self.init(title) { EmptyView() }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Spacing.section) {
        SectionHeader("Recent workouts")
        SectionHeader("Exercises") {
            Button("Edit") {}
                .foregroundStyle(Color.ds.primary)
        }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.ds.bg)
    .preferredColorScheme(.dark)
}
