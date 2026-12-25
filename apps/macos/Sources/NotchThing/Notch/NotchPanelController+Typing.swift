import AppKit

/// The notch stays open while someone is typing in it, wherever the pointer goes.
extension NotchPanelController {
    /// Text left from last time, or a box that is only focused, doesn't count.
    var isTyping: Bool {
        guard hasTyped, let panel, panel.isKeyWindow, let editor = panel.firstResponder as? NSTextView else { return false }
        return !editor.string.isEmpty
    }

    func noteTyping(in editor: ObjectIdentifier?) {
        if let editor, let focused = panel?.firstResponder, editor == ObjectIdentifier(focused) { hasTyped = true }
    }

    /// Returns once typing is over, with a moment to read what the plugin answers.
    func waitWhileTyping() async {
        guard isTyping else { return }
        while isTyping, !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(300))
        }
        hasTyped = false
        try? await Task.sleep(for: .milliseconds(1200))
    }
}
