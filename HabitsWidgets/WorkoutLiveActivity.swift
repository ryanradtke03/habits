import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// The workout in progress on the Lock Screen and in the Dynamic Island.
///
/// The Lock Screen card (L4) is a placeholder for now.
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
                        .font(Font.ds.footnote)
                        .foregroundStyle(Color.ds.textSecondary)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    WorkoutTimer(startedAt: context.attributes.startedAt)
                        .font(Font.ds.footnote)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    NextSetRow(sessionID: context.attributes.sessionID, state: context.state)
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
            .widgetURL(context.attributes.sessionURL)
        }
    }

    /// Wide enough for "1:23:45". Without a limit the timer text takes the whole island.
    private static let compactTimerWidth: CGFloat = 64
}

/// The next planned set and a button that logs it without opening the app (L3 expanded view).
struct NextSetRow: View {
    let sessionID: UUID
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        if let next = state.next {
            HStack(spacing: Spacing.md) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(next.exerciseName)
                        .font(Font.ds.headline)
                        .foregroundStyle(Color.ds.text)
                    Text(next.detail)
                        .font(Font.ds.subheadline.monospacedDigit())
                        .foregroundStyle(Color.ds.textSecondary)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                Button(intent: LogSetIntent(sessionID: sessionID, next: next)) {
                    Text("Log Set")
                        .font(Font.ds.headline)
                        .padding(.horizontal, Spacing.lg)
                        .frame(minHeight: Spacing.minTapTarget)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.ds.bg)
                .background(Color.ds.primary, in: .capsule)
                .accessibilityLabel("Log set: \(next.exerciseName), \(next.detail)")
            }
        } else {
            Label("All planned sets done", systemImage: "checkmark.circle.fill")
                .font(Font.ds.headline)
                .foregroundStyle(Color.ds.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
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
