import SwiftUI

private struct StripWidthKey: PreferenceKey {
    nonisolated(unsafe) static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

/// True 1:1 click-and-drag horizontal Touch Bar strip with elastic rubber-band edges and dynamic alpha fades.
/// Works on macOS 14+ without requiring two-finger scroll wheels or fighting Button mouse-tracking loops.
struct TouchBarDraggableStrip<Content: View>: View {
    @ViewBuilder let content: (_ isDragging: Bool) -> Content

    @State private var viewportWidth: CGFloat = 0
    @State private var contentWidth: CGFloat = 0
    @State private var scrollOffset: CGFloat = 0
    @State private var dragStartOffset: CGFloat?
    @State private var didDrag = false
    @State private var activeRect: CGRect?

    private var minOffset: CGFloat {
        min(0, viewportWidth - contentWidth - 4)
    }

    private var hasLeftOverflow: Bool { scrollOffset < -4 }
    private var hasRightOverflow: Bool { scrollOffset > minOffset + 4 }

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 2) {
                content(didDrag)
            }
            .padding(.trailing, 4)
            .coordinateSpace(name: TouchBarStrip.space)
            .fixedSize(horizontal: true, vertical: false)
            .background(
                GeometryReader { inner in
                    Color.clear.preference(key: StripWidthKey.self, value: inner.size.width)
                }
            )
            .offset(x: scrollOffset)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .leading)
            .clipped()
            .mask(edgeFadeMask)
            .contentShape(Rectangle())
            .highPriorityGesture(
                DragGesture(minimumDistance: 5, coordinateSpace: .local)
                    .onChanged { val in
                        if dragStartOffset == nil {
                            dragStartOffset = scrollOffset
                        }
                        if abs(val.translation.width) > 5 {
                            didDrag = true
                        }
                        let raw = (dragStartOffset ?? 0) + val.translation.width
                        let minX = minOffset
                        if raw > 0 {
                            scrollOffset = raw * 0.32
                        } else if raw < minX {
                            scrollOffset = minX + (raw - minX) * 0.32
                        } else {
                            scrollOffset = raw
                        }
                    }
                    .onEnded { val in
                        let start = dragStartOffset ?? scrollOffset
                        let projected = start + val.translation.width + (val.predictedEndTranslation.width - val.translation.width) * 0.25
                        let clamped = max(minOffset, min(0, projected))
                        dragStartOffset = nil
                        withAnimation(MagnetiteMotion.morph) {
                            scrollOffset = clamped
                        }
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(80))
                            didDrag = false
                        }
                    }
            )
            .onAppear { viewportWidth = geo.size.width; reveal() }
            .onChange(of: geo.size.width) { _, newWidth in
                viewportWidth = newWidth
                reveal()
            }
        }
        .frame(height: 22)
        .onPreferenceChange(StripActiveKey.self) { activeRect = $0; reveal() }
        .onPreferenceChange(StripWidthKey.self) { contentWidth = $0; reveal() }
    }

    /// Keeps the open tab on screen, moving no further than it has to.
    private func reveal() {
        guard viewportWidth > 0, dragStartOffset == nil else { return }
        var x = scrollOffset
        if let a = activeRect {
            if a.maxX + x > viewportWidth - 18 { x = viewportWidth - 18 - a.maxX }
            if a.minX + x < 0 { x = -a.minX }
        }
        scrollOffset = max(minOffset, min(0, x))
    }

    private var edgeFadeMask: some View {
        let stops: [Gradient.Stop] = switch (hasLeftOverflow, hasRightOverflow) {
        case (true, true):
            [
                .init(color: .clear, location: 0.0),
                .init(color: .black, location: 0.09),
                .init(color: .black, location: 0.91),
                .init(color: .clear, location: 1.0)
            ]
        case (true, false):
            [
                .init(color: .clear, location: 0.0),
                .init(color: .black, location: 0.09),
                .init(color: .black, location: 1.0)
            ]
        case (false, true):
            [
                .init(color: .black, location: 0.0),
                .init(color: .black, location: 0.91),
                .init(color: .clear, location: 1.0)
            ]
        case (false, false):
            [
                .init(color: .black, location: 0.0),
                .init(color: .black, location: 1.0)
            ]
        }
        return LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
    }
}

/// Drag-friendly tab pill used inside `TouchBarDraggableStrip` and compact Touch Bar tray
/// so click-and-drag never gets swallowed by Button's AppKit mouse-tracking loop.
struct TouchBarDraggableTabPill: View {
    let icon: String
    let title: String
    let isActive: Bool
    let showTitle: Bool
    let isDragging: Bool
    let onSelect: () -> Void

    init(
        icon: String,
        title: String,
        isActive: Bool,
        showTitle: Bool = true,
        isDragging: Bool,
        onSelect: @escaping () -> Void
    ) {
        self.icon = icon
        self.title = title
        self.isActive = isActive
        self.showTitle = showTitle
        self.isDragging = isDragging
        self.onSelect = onSelect
    }

    var body: some View {
        HStack(spacing: showTitle ? 5 : 0) {
            Image(systemName: icon)
                .font(.system(size: 10.5, weight: isActive ? .semibold : .medium))
            if showTitle {
                Text(title)
                    .font(.system(size: 11, weight: isActive ? .semibold : .medium))
                    .lineLimit(1)
                    .transition(.opacity.combined(with: .scale(scale: 0.88, anchor: .leading)))
            }
        }
        .foregroundStyle(isActive ? Color.white : MagnetiteColor.textSecondary)
        .padding(.horizontal, showTitle ? 9 : 7)
        .padding(.vertical, 4)
        .background {
            if isActive {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.white.opacity(0.18))
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .onTapGesture {
            guard !isDragging else { return }
            onSelect()
        }
        .accessibilityLabel(title)
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
        .help(title)
    }
}

enum TouchBarStrip {
    static let space = "touchBarStrip"
}

/// Where the open tab sits inside the strip.
struct StripActiveKey: PreferenceKey {
    static let defaultValue: CGRect? = nil
    static func reduce(value: inout CGRect?, nextValue: () -> CGRect?) { value = nextValue() ?? value }
}
