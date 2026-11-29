import SwiftUI

struct SpotlightReorderList<RowContent: View>: View {
    private static var listSpace: String { "spotlightReorderSpace" }
    private static var rowHeight: CGFloat { 46 }
    private static var rowSpacing: CGFloat { 4 }
    private static var rowStep: CGFloat { rowHeight + rowSpacing }

    let tracks: [TrackRecord]
    let canReorder: Bool
    @Binding var selectedTrackID: UUID?
    let onDoubleTap: (TrackRecord) -> Void
    let onReorder: (UUID, UUID) -> Void
    @ViewBuilder let rowContent: (TrackRecord, Bool, Bool) -> RowContent

    @State private var draggingID: UUID?
    @State private var dragOriginSlotY: CGFloat = 0
    @State private var dragStartLocationY: CGFloat = 0
    @State private var dragStartLocationX: CGFloat = 0
    @State private var dragDesiredSlotY: CGFloat = 0
    @State private var dragOffsetX: CGFloat = 0
    @State private var activeSlotIndex: Int = 0
    @State private var squeezedRowIDs: Set<UUID> = []
    @State private var settlingID: UUID?

    private var fluidElastic: Animation {
        MagnetiteMotion.reduceMotion
            ? .easeOut(duration: 0.15)
            : .interpolatingSpring(stiffness: 260, damping: 22)
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            ZStack(alignment: .top) {
                if draggingID != nil {
                    radialGapGlowSlot
                }

                VStack(spacing: Self.rowSpacing) {
                    ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                        let isDragging = draggingID == track.id
                        let isSqueezed = squeezedRowIDs.contains(track.id)
                        let isSettling = settlingID == track.id

                        rowContent(track, false, isSettling)
                            .opacity(isDragging ? 0 : 1)
                            .scaleEffect(isSqueezed && !MagnetiteMotion.reduceMotion ? 0.968 : 1.0)
                            .animation(fluidElastic, value: isSqueezed)
                            .animation(.easeOut(duration: 0.18), value: isSettling)
                            .onTapGesture(count: 2) {
                                selectedTrackID = track.id
                                onDoubleTap(track)
                            }
                            .onTapGesture(count: 1) {
                                selectedTrackID = track.id
                            }
                            .gesture(reorderGesture(for: track, at: index), isEnabled: canReorder)
                    }
                }

                if let draggingID, let draggedTrack = tracks.first(where: { $0.id == draggingID }) {
                    rowContent(draggedTrack, true, false)
                        .scaleEffect(MagnetiteMotion.reduceMotion ? 1.0 : 1.025)
                        .offset(x: dragOffsetX, y: dragDesiredSlotY)
                        .zIndex(100)
                        .allowsHitTesting(false)
                }
            }
            .coordinateSpace(name: Self.listSpace)
            .padding(.horizontal, 8)
            .padding(.vertical, 8)
        }
        .onChange(of: canReorder) { _, enabled in
            if !enabled { resetDragState() }
        }
        .onDisappear { resetDragState() }
    }

    private var radialGapGlowSlot: some View {
        RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous)
            .fill(
                RadialGradient(
                    colors: [
                        MagnetiteColor.textPrimary.opacity(0.12),
                        MagnetiteColor.textPrimary.opacity(0.02),
                        .clear
                    ],
                    center: .center,
                    startRadius: 4,
                    endRadius: 200
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
            )
            .frame(height: Self.rowHeight)
            .offset(y: CGFloat(activeSlotIndex) * Self.rowStep)
            .animation(fluidElastic, value: activeSlotIndex)
            .allowsHitTesting(false)
            .transition(.opacity)
    }

    private func reorderGesture(for track: TrackRecord, at index: Int) -> some Gesture {
        DragGesture(minimumDistance: 5, coordinateSpace: .named(Self.listSpace))
            .onChanged { value in
                if draggingID == nil {
                    selectedTrackID = track.id
                    draggingID = track.id
                    activeSlotIndex = index
                    dragOriginSlotY = CGFloat(index) * Self.rowStep
                    dragDesiredSlotY = dragOriginSlotY
                    dragStartLocationY = value.startLocation.y
                    dragStartLocationX = value.startLocation.x
                }
                guard draggingID == track.id else { return }

                let maxSlotY = CGFloat(max(0, tracks.count - 1)) * Self.rowStep
                let rawY = dragOriginSlotY + (value.location.y - dragStartLocationY)
                dragDesiredSlotY = min(maxSlotY + 6, max(-6, rawY))

                let dx = (value.location.x - dragStartLocationX) * 0.06
                dragOffsetX = MagnetiteMotion.reduceMotion ? 0 : min(6, max(-6, dx))

                let currentIdx = tracks.firstIndex(where: { $0.id == track.id }) ?? index
                let targetIdx = min(
                    max(0, tracks.count - 1),
                    max(0, Int((dragDesiredSlotY / Self.rowStep).rounded()))
                )

                if targetIdx != currentIdx, tracks.indices.contains(targetIdx) {
                    let displacedID = tracks[targetIdx].id
                    activeSlotIndex = targetIdx
                    withAnimation(fluidElastic) {
                        onReorder(track.id, displacedID)
                    }
                    triggerNeighborSqueeze(for: displacedID)
                }
            }
            .onEnded { _ in
                guard draggingID == track.id else { return }
                resetDragState()
                triggerSettleFlash(for: track.id)
            }
    }

    private func resetDragState() {
        withAnimation(fluidElastic) {
            draggingID = nil
            dragOffsetX = 0
        }
    }

    private func triggerNeighborSqueeze(for id: UUID) {
        guard !MagnetiteMotion.reduceMotion else { return }
        _ = withAnimation(fluidElastic) {
            squeezedRowIDs.insert(id)
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(140))
            _ = withAnimation(fluidElastic) {
                squeezedRowIDs.remove(id)
            }
        }
    }

    private func triggerSettleFlash(for id: UUID) {
        settlingID = id
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(210))
            if settlingID == id {
                settlingID = nil
            }
        }
    }
}
