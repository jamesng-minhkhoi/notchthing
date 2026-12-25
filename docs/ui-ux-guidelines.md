# NotchThing — macOS Notch HUD UI/UX Engineering Guidelines

Binding UI/UX engineering rules learned from real macOS 14.2+ / hardware-notch regressions. Every rule below is enforced either by `./scripts/verify.sh` or `NotchUIContractTests.swift`.

---

## 1. Physical MacBook Pro Camera Safe Zones (`186×34pt`)
- **Wide Overview (`744pt`):** Always reserve `Spacer(minLength: 186)` between the left `⊞ Overview` wing and the right plugin pill tray when `isWideOverview && hasHardwareNotch`.
- **Toasts in an open Overview keep `744pt`:** only the height follows the message. A toast raised from the closed notch stays compact (`expandedWidth + 22`).
- **Closed notch around a real camera:** `CameraWings` lays out two equal wings beside the notch width macOS reports (`auxiliaryTopLeftArea`/`RightArea`). It is never wider than its content and never fills the panel, which would cover the menu bar.
- **Dedicated Plugin View (`460pt`) & Expanded Touch Bar Strip:** Always reserve `max(34, windowState.hardwareNotchHeight + 2)` top padding on hardware-notch Macs so no tab or control ever sits behind the physical camera cutout.
- **NEVER** allow navigator controls to center-align across the top `34pt` of a hardware-notch display.

## 2. Right-Aligned Shrink-Wrap Pill & Touch Bar Control Strip
- **Shrink-wrap first:** Always wrap horizontal pill trays in `ViewThatFits(in: .horizontal)` with a leading `Spacer(minLength: 0)` so the pill container hugs its content tightly and aligns flush right next to `+`.
- **Full-width ONLY on overflow:** Never place a raw `GeometryReader` or `ScrollView(.horizontal)` unconditionally inside a right-aligned pill — both expand greedily to `maxWidth: .infinity` and create dead black voids.
- **Icon-only inactive, Icon + Title active:** Inactive plugin tabs render as compact icons (with `.help(title)` tooltips); the active tab smoothly reveals its title.
- **Overflow threshold (`> 5` tabs):** Cap the compact right tray at `4` icons + left chevron `‹`. Clicking `‹` expands the **current row itself** leftward (Touch Bar Control Strip), tucking `⊞ Overview` aside.

## 3. True macOS Click-and-Drag Horizontal Strips
- **NEVER** use `ScrollView(.horizontal)` with child `Button`s when click-and-drag panning is expected — macOS `ScrollView` ignores mouse-drag gestures and `Button` swallows pointer drags.
- **DO** use `TouchBarDraggableStrip` + `TouchBarDraggableTabPill` (`.simultaneousGesture(DragGesture(minimumDistance: 5))` + `onTapGesture` guarded by `!isDragging`) with `0.32×` elastic edge resistance and dynamic left/right alpha edge-fade masks.

## 4. Uniform Clamped Overview Cards (`172pt`) & Drag Pagination
- **Hard-clamp inside the card:** Apply `.frame(maxWidth: .infinity, minHeight: height, maxHeight: height, alignment: .topLeading).clipped()` *inside* `StudioOLEDCard` before `.clipShape(...)` so tall dynamic plugin lists (e.g., 6+ AI Agents) never overflow the HUD bottom.
- **Vertical overflow inside cards:** Wrap dynamic plugin nodes in `ViewThatFits(in: .vertical)` → `ScrollView(.vertical, showsIndicators: false)`.
- **NEVER use `LazyVGrid`** inside a borderless auto-sizing `NSHostingView` (`NSPanel`) — triggers AppKit `__NSWindowGetDisplayCycleObserverForLayout` `SIGABRT`. Use non-lazy `HStack`/`VStack` rows with horizontal swipe pagination (`cardsPerPage = 4`): two-finger trackpad swipe + click-drag via `.trackpadSwipe`, current ± 1 page rendered side by side, clickable page dots (no ‹ › arrow buttons).

- **Say it once:** a card's header leaves out its closed-notch text when the card already shows it (`NotchAuraStyle.shows`). The small grid shows every plugin and scrolls; plugins give it one useful line with `summary`.

## 5. Unified Single-Container Morph & Calm Hardware Physics
- **Single continuous silhouette:** Never branch `if isExpanded ... else if useNotchStyle ... else ...` into separate `.background`/`.clipShape` trees. Drive one `NotchMorphShape` (`topEarRadius`, `topCornerRadius`, `bottomRadius`) via `NotchMorphMetrics.resolve(...)`.
- **Refined Magnetic spring contract:**
  - `expand` / `morph`: `response: 0.38, dampingFraction: 0.84`
  - `collapse`: `response: 0.34, dampingFraction: 0.88`
  - **NEVER** use `dampingFraction < 0.78` on the `744pt` HUD (causes aggressive slingshot bounce).
  - Always respect `NSWorkspace.shared.accessibilityDisplayShouldReduceMotion` (degrade to `.easeOut(duration: 0.14–0.16)`).
- **Transparent panel breathing room:** Keep `NSPanel` bounds slightly wider/taller (`800×330` in Studio mode) than the rendered HUD (`744pt`) so shadows and micro-settle never clip.

## 6. Screenshot & Screen-Share Visibility Default
- **Default `hideInScreenShare = false`:** `panel.sharingType = .none` hides NotchThing from macOS `⌘⇧4` Screenshots as well as Zoom/Meet. Keep it opt-in under **Settings → Displays**.

## 7. Interactive Browser Prototype Gate (Design Alignment)
- Before modifying HUD layout, navigation, or motion physics, validate intent in a self-contained browser prototype with **persistent DOM** (never wipe `innerHTML` mid-transition) and real spring/drag physics.
