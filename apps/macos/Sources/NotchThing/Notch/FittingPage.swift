import SwiftUI

/// A page as tall as its content, until the panel runs out of room. Then it scrolls, so nothing a plugin
/// draws is ever out of reach.
struct FittingPage<Content: View>: View {
    /// Room for glows and hover outlines, which a scroll view would otherwise cut off.
    private static var bleed: CGFloat { 20 }
    @ViewBuilder let content: Content

    var body: some View {
        IdealHeightUpToProposal {
            ScrollViewReader { scroller in
                ScrollView(.vertical, showsIndicators: false) {
                    content.padding(.horizontal, Self.bleed)
                }
                .scrollBounceBehavior(.basedOnSize)
                // The arrow keys can reach a tile that is scrolled away.
                .onPreferenceChange(SelectedTileKey.self) { id in
                    MainActor.assumeIsolated { if let id { scroller.scrollTo(id) } }
                }
            }
            .padding(.horizontal, -Self.bleed)
        }
    }
}

/// The tile the keyboard is on, so its page can scroll to it.
struct SelectedTileKey: PreferenceKey {
    static let defaultValue: String? = nil
    static func reduce(value: inout String?, nextValue: () -> String?) { value = value ?? nextValue() }
}

private struct IdealHeightUpToProposal: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let page = subviews.first else { return .zero }
        let ideal = page.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
        return CGSize(width: proposal.width ?? ideal.width, height: min(ideal.height, max(48, proposal.height ?? ideal.height)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}
