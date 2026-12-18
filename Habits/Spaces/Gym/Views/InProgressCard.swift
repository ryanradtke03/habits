import SwiftUI

/// The unfinished workout at the top of History: what it is, when it started, how many sets are
/// logged, and a Resume button.
struct InProgressCard: View {
    let session: Session
    let onResume: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .footnote) private var dotSize = Spacing.sm

    var body: some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.md))
            : AnyLayout(HStackLayout(spacing: Spacing.md))

        layout {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                HStack(spacing: Spacing.sm) {
                    Circle()
                        .fill(Color.ds.accent)
                        .frame(width: dotSize, height: dotSize)
                        .accessibilityHidden(true)
                    Text("In progress")
                        .font(Font.ds.footnote)
                        .foregroundStyle(Color.ds.accent)
                }
                Text(session.title)
                    .font(Font.ds.headline)
                    .foregroundStyle(Color.ds.text)
                Text(InProgressCardSpec.detail(startedAt: session.createdAt, setsLogged: session.setsLogged))
                    .font(Font.ds.subheadline.monospacedDigit())
                    .foregroundStyle(Color.ds.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)

            PillButton("Resume", systemImage: "play.fill", role: .accent, action: onResume)
        }
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.lg)
        .background(Color.ds.fill, in: .rect(cornerRadius: Radius.section))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("gym-in-progress")
    }
}

/// The text logic behind `InProgressCard`, kept out of the view so it is easy to test.
enum InProgressCardSpec {
    /// Start time and sets logged, e.g. "Started 5:30 PM · 2 sets". A workout left open since
    /// an earlier day also shows its date.
    static func detail(
        startedAt start: Date,
        setsLogged: Int,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> String {
        let isToday = calendar.isDate(start, inSameDayAs: now)
        var style = Date.FormatStyle(date: isToday ? .omitted : .abbreviated, time: .shortened)
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        return "Started \(start.formatted(style)) · \(setsLogged) \(setsLogged == 1 ? "set" : "sets")"
    }
}

#Preview(traits: .sampleData) {
    @Previewable @Environment(GymStore.self) var store

    ScrollView {
        if let session = try? store.inProgressSession() {
            InProgressCard(session: session) {}
            InProgressCard(session: session) {}
                .dynamicTypeSize(.accessibility5)
        }
    }
    .padding(Spacing.lg)
    .background(Color.ds.bg)
    .preferredColorScheme(.dark)
}
