import SwiftUI

extension NotchHUDView {
    /// Moving onto a pill leaves the notch first, so a drag only ends once it has been over nothing for a moment.
    func setDragZone(_ zone: String, _ isOver: Bool) {
        if isOver { dragZones.insert(zone) } else { dragZones.remove(zone) }
        dragExitTask?.cancel()
        guard dragZones.isEmpty else {
            if !windowState.isDraggingOver { onDragEntered() }
            return
        }
        dragExitTask = Task {
            try? await Task.sleep(for: .milliseconds(80))
            if !Task.isCancelled { onDragExited() }
        }
    }

    func handleDrop(providers: [NSItemProvider], destination: DropDestination) -> Bool {
        dragExitTask?.cancel()
        dragZones = []
        onDragExited()
        NotchDropLoader.load(from: providers, onLoaded: { [onDropped] in onDropped($0, destination) }, onFailed: onDropFailed)
        return true
    }
}
