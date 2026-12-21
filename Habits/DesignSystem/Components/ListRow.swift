import SwiftUI

/// One row of a grouped section: title, optional subtitle, leading SF Symbol, trailing value,
/// chevron and accessory.
///
/// Given an `action`, the whole row is one button at least `Spacing.minTapTarget` tall. At
/// accessibility text sizes the value moves under the title so nothing is clipped.
struct ListRow<Accessory: View>: View {
    let title: String
    let subtitle: String?
    let icon: String?
    let value: String?
    let showsChevron: Bool
    let action: (() -> Void)?
    let accessory: Accessory

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var iconWidth = Spacing.rowIcon

    init(
        _ title: String,
        subtitle: String? = nil,
        icon: String? = nil,
        value: String? = nil,
        showsChevron: Bool = false,
        action: (() -> Void)? = nil,
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.value = value
        self.showsChevron = showsChevron
        self.action = action
        self.accessory = accessory()
    }

    var body: some View {
        Group {
            if let action {
                Button(action: action) { row }
                    .buttonStyle(ListRowButtonStyle())
                    .accessibilityLabel(label)
            } else {
                row
            }
        }
        .containerValue(
            \.dsSeparatorLeading,
            ListRowSpec.separatorLeading(hasIcon: icon != nil, iconWidth: iconWidth)
        )
    }

    private var label: String {
        ListRowSpec.accessibilityLabel(title: title, subtitle: subtitle, value: value)
    }

    private var row: some View {
        HStack(spacing: Spacing.md) {
            if let icon {
                Image(systemName: icon)
                    .font(Font.ds.body)
                    .foregroundStyle(Color.ds.primary)
                    .frame(width: iconWidth)
                    .accessibilityHidden(true)
            }

            textBlock
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(label)

            accessory

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(Font.ds.footnote)
                    .foregroundStyle(Color.ds.textSecondary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.md)
        .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget, alignment: .leading)
        .contentShape(.rect)
    }

    private var textBlock: some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xs))
            // With a subtitle the value sits at the middle of both lines, level with the chevron.
            : AnyLayout(HStackLayout(alignment: subtitle == nil ? .firstTextBaseline : .center, spacing: Spacing.md))

        return layout {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(title)
                    .font(Font.ds.body)
                    .foregroundStyle(Color.ds.text)
                if let subtitle {
                    Text(subtitle)
                        .font(Font.ds.subheadline)
                        .foregroundStyle(Color.ds.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let value {
                Text(value)
                    .font(Font.ds.body.monospacedDigit())
                    .foregroundStyle(Color.ds.textSecondary)
                    .multilineTextAlignment(dynamicTypeSize.isAccessibilitySize ? .leading : .trailing)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

extension ListRow where Accessory == EmptyView {
    init(
        _ title: String,
        subtitle: String? = nil,
        icon: String? = nil,
        value: String? = nil,
        showsChevron: Bool = false,
        action: (() -> Void)? = nil
    ) {
        self.init(
            title, subtitle: subtitle, icon: icon, value: value, showsChevron: showsChevron, action: action
        ) { EmptyView() }
    }
}

/// The logic behind `ListRow`, kept out of the generic view so it is easy to call and test.
enum ListRowSpec {
    /// What VoiceOver reads for the row: title, subtitle and value, skipping empty parts.
    static func accessibilityLabel(title: String, subtitle: String?, value: String?) -> String {
        [title, subtitle, value]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }

    /// Where the separator under this row starts: at the row's text, after the icon if any.
    static func separatorLeading(hasIcon: Bool, iconWidth: CGFloat) -> CGFloat {
        hasIcon ? Spacing.xl + iconWidth + Spacing.md : Spacing.xl
    }
}

extension ContainerValues {
    /// Where `GroupedSection` starts the separator under a row. `ListRow` sets it to its text.
    @Entry var dsSeparatorLeading: CGFloat?
}

/// Highlights the whole row while pressed, like a Settings row, and fades a disabled one.
private struct ListRowButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(isEnabled ? 1 : Color.ds.disabledOpacity)
            .background(configuration.isPressed ? Color.ds.fillStrong : Color.clear)
    }
}

#Preview {
    VStack(spacing: Spacing.lg) {
        ListRow("Bench Press")
        ListRow("Squat", subtitle: "5 × 5", icon: "figure.strengthtraining.traditional", value: "225 lb")
        ListRow("Units", value: "Pounds", showsChevron: true) {}
        ListRow("Rest timer", icon: "timer") {
            Toggle("Rest timer", isOn: .constant(true))
                .labelsHidden()
        }
    }
    .background(Color.ds.fill)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.ds.bg)
    .preferredColorScheme(.dark)
}
