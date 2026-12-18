import SwiftUI

/// The floating Liquid Glass bar that switches between History and Library.
///
/// Like the system tab bar, its labels stop growing at the first accessibility text size so the
/// bar never covers the content. Above that, touching and holding a tab shows it enlarged.
struct GymTabBar: View {
    @Binding var selection: GymTab

    @Namespace private var highlight

    var body: some View {
        HStack(spacing: 0) {
            ForEach(GymTab.allCases) { tab in
                button(for: tab)
            }
        }
        .padding(Spacing.xs)
        .dsGlass()
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .dsAnimation(.quick, value: selection)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
    }

    private func button(for tab: GymTab) -> some View {
        let isSelected = tab == selection

        return Button {
            selection = tab
        } label: {
            VStack(spacing: Spacing.xs) {
                Image(systemName: tab.icon)
                    .font(Font.ds.headline)
                Text(tab.title)
                    .font(Font.ds.caption)
            }
            .foregroundStyle(isSelected ? AnyShapeStyle(Color.ds.primary) : AnyShapeStyle(Color.ds.text))
            .padding(.horizontal, Spacing.xl)
            .padding(.vertical, Spacing.sm)
            .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
            .background {
                if isSelected {
                    Radius.pill
                        .fill(Color.ds.primaryFill)
                        .matchedGeometryEffect(id: "selection", in: highlight)
                }
            }
            .contentShape(Radius.pill)
        }
        .buttonStyle(DSPressButtonStyle())
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("gym-tab-\(tab.rawValue)")
        .accessibilityShowsLargeContentViewer {
            Label(tab.title, systemImage: tab.icon)
        }
    }
}

#Preview {
    @Previewable @State var selection = GymTab.initial

    GymTabBar(selection: $selection)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LinearGradient(colors: [.blue, .orange], startPoint: .top, endPoint: .bottom))
        .preferredColorScheme(.dark)
}
