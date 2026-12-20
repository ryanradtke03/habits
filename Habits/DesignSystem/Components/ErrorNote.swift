import SwiftUI

/// One line that says what to fix, under the thing that needs fixing. `GroupedSection` shows one
/// when it has an `error`.
struct ErrorNote: View {
    private let message: String

    init(_ message: String) {
        self.message = message
    }

    var body: some View {
        Text("\(Image(systemName: "exclamationmark.circle.fill")) \(message)")
            .font(Font.ds.footnote.weight(.regular))
            .foregroundStyle(Color.ds.destructive)
            .accessibilityLabel(message)
            .padding(.horizontal, Spacing.xl)
            .fixedSize(horizontal: false, vertical: true)
    }
}

extension View {
    /// Tints a row of a `GroupedSection` that needs fixing. Color alone isn't enough: also give the
    /// section an `error`.
    func needsFixing(_ needsFixing: Bool) -> some View {
        background(needsFixing ? Color.ds.destructiveFill : .clear)
    }
}

#Preview {
    GroupedSection("Title", error: "Give the template a title") {
        ListRow("Bench Press", subtitle: "3 × 10, no weight yet") {}
            .needsFixing(true)
        ListRow("Dips", subtitle: "3 × 10 @ BW") {}
    }
    .padding(Spacing.lg)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.ds.bg)
    .preferredColorScheme(.dark)
}
