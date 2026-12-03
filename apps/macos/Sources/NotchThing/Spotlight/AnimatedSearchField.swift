import SwiftUI

struct AnimatedSearchField: View {
    @Binding var text: String
    let placeholder: String
    var isFocused: FocusState<Bool>.Binding

    @State private var isClearing = false
    @State private var mistGlow = false
    @State private var placeholderDropOffset: CGFloat = 0
    @State private var placeholderBlur: CGFloat = 0
    @State private var popID = UUID()
    @State private var lastTypedIndex: Int = -1

    var body: some View {
        HStack(spacing: MagnetiteSpace.s3) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(MagnetiteColor.textSecondary)
                .scaleEffect(isClearing ? 0.9 : 1.0)
                .animation(MagnetiteMotion.primitive, value: isClearing)

            ZStack(alignment: .leading) {
                let useAnimatedGlyphs = text.count <= 38

                if text.isEmpty && !isClearing {
                    Text(placeholder)
                        .font(MagnetiteFont.spotlightInput)
                        .foregroundStyle(MagnetiteColor.textMuted)
                        .offset(y: placeholderDropOffset)
                        .blur(radius: placeholderBlur)
                        .allowsHitTesting(false)
                }

                TextField("", text: $text)
                    .textFieldStyle(.plain)
                    .font(MagnetiteFont.spotlightInput)
                    .foregroundStyle(useAnimatedGlyphs || isClearing ? .clear : MagnetiteColor.textPrimary)
                    .tint(MagnetiteColor.textPrimary)
                    .focused(isFocused)

                if useAnimatedGlyphs {
                    HStack(spacing: 0) {
                        ForEach(Array(text.enumerated()), id: \.offset) { idx, ch in
                            PopInGlyph(
                                character: ch,
                                shouldPop: idx == lastTypedIndex,
                                popTrigger: popID
                            )
                        }
                    }
                    .allowsHitTesting(false)
                    .opacity(isClearing ? 0 : 1)
                    .offset(y: isClearing ? 12 : 0)
                    .blur(radius: isClearing ? 2.5 : 0)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .clipped()

            if !text.isEmpty && !isClearing {
                Button(action: triggerClearDissolve) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(MagnetiteColor.textSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
                .transition(.scale(scale: 0.75).combined(with: .opacity))
            }
        }
        .background(
            LinearGradient(
                colors: [.clear, Color.white.opacity(mistGlow ? 0.12 : 0), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .allowsHitTesting(false)
        )
        .onChange(of: text) { oldVal, newVal in
            if newVal.count > oldVal.count, newVal.hasPrefix(oldVal) {
                lastTypedIndex = newVal.count - 1
                popID = UUID()
            } else {
                lastTypedIndex = -1
            }
        }
    }

    private func triggerClearDissolve() {
        if MagnetiteMotion.reduceMotion {
            text = ""
            return
        }
        withAnimation(.easeIn(duration: 0.18)) {
            isClearing = true
            mistGlow = true
        }
        Task {
            try? await Task.sleep(for: .milliseconds(170))
            text = ""
            isClearing = false
            placeholderDropOffset = -8
            placeholderBlur = 2.0
            withAnimation(.spring(response: 0.26, dampingFraction: 0.82)) {
                placeholderDropOffset = 0
                placeholderBlur = 0
                mistGlow = false
            }
        }
    }
}

private struct PopInGlyph: View {
    let character: Character
    let shouldPop: Bool
    let popTrigger: UUID

    @State private var yOffset: CGFloat = 0
    @State private var scale: CGFloat = 1
    @State private var blurRadius: CGFloat = 0
    @State private var opacity: Double = 1

    var body: some View {
        Text(String(character))
            .font(MagnetiteFont.spotlightInput)
            .foregroundStyle(MagnetiteColor.textPrimary)
            .offset(y: yOffset)
            .scaleEffect(scale)
            .blur(radius: blurRadius)
            .opacity(opacity)
            .onAppear {
                guard shouldPop, !MagnetiteMotion.reduceMotion else { return }
                yOffset = 8
                scale = 0.70
                blurRadius = 1.6
                opacity = 0.2
                withAnimation(.spring(response: 0.26, dampingFraction: 0.72)) {
                    yOffset = 0
                    scale = 1.0
                    blurRadius = 0
                    opacity = 1
                }
            }
    }
}
