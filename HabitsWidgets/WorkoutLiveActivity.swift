import ActivityKit
import SwiftUI
import WidgetKit

/// The workout in progress on the Lock Screen and in the Dynamic Island.
///
/// The Lock Screen card (L4) and expanded island (L3) are placeholders for now.
struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            HStack {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(context.attributes.title)
                        .font(Font.ds.headline)
                        .foregroundStyle(Color.ds.text)
                    Text("\(context.state.setsDone) of \(context.state.setsPlanned) sets")
                        .font(Font.ds.subheadline)
                        .foregroundStyle(Color.ds.primary)
                }
                Spacer()
                WorkoutTimer(startedAt: context.attributes.startedAt)
                    .font(Font.ds.title.monospacedDigit())
            }
            .padding(Spacing.lg)
            .activityBackgroundTint(Color.ds.bg)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(context.attributes.title)
                        .font(Font.ds.headline)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    WorkoutTimer(startedAt: context.attributes.startedAt)
                        .font(Font.ds.headline.monospacedDigit())
                }
            } compactLeading: {
                Label("\(context.state.setsDone)", systemImage: "dumbbell.fill")
                    .labelStyle(.titleAndIcon)
                    .font(Font.ds.headline.monospacedDigit())
                    .foregroundStyle(Color.ds.primary)
                    .accessibilityLabel("\(context.state.setsDone) sets done")
            } compactTrailing: {
                WorkoutTimer(startedAt: context.attributes.startedAt)
                    .font(Font.ds.headline)
                    .frame(maxWidth: Self.compactTimerWidth, alignment: .trailing)
            } minimal: {
                SetsProgressRing(state: context.state)
            }
        }
    }

    /// Wide enough for "1:23:45". Without a limit the timer text takes the whole island.
    private static let compactTimerWidth: CGFloat = 64
}

/// Sets done out of sets planned, as a ring that fills clockwise from the top (L2 minimal view).
struct SetsProgressRing: View {
    let state: WorkoutActivityAttributes.ContentState

    private static let lineWidth: CGFloat = 3

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.ds.primaryFill, lineWidth: Self.lineWidth)
            Circle()
                .trim(from: 0, to: state.progress)
                .stroke(Color.ds.primary, style: StrokeStyle(lineWidth: Self.lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(Self.lineWidth / 2)
        .accessibilityElement()
        .accessibilityLabel("\(state.setsDone) of \(state.setsPlanned) sets done")
    }
}

/// Time since the workout started, counting up, in the accent color.
struct WorkoutTimer: View {
    let startedAt: Date

    var body: some View {
        Text(timerInterval: startedAt...Date.distantFuture, countsDown: false)
            .monospacedDigit()
            .multilineTextAlignment(.trailing)
            .foregroundStyle(Color.ds.accent)
    }
}
