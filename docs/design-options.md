# UI/UX Design Spec (Locked Direction v2)

## Why v1 Felt Cluttered & What Changed
v1 crammed playback, search, folder chips, tag pills, and source-colored badges into a single notch dropdown. Based on UX research, v2 adopts **Apple / Magnetite restraint** with progressive disclosure:

1. **Ultra-Minimal Player-First Notch HUD (`410pt` wide):**
   - **Visible by default:** Album artwork (`64×64pt`, rounded `13pt`), track title, artist + source name, 4-bar equalizer, transport (`Prev`, `Pause/Play`, `Next`), monochrome SF Symbols (`Video`, `Lyrics`, `Audio Output`, `Open Library`), and `4→7pt` Precision Pill Scrub with flanking `SF Mono` timestamps.
   - **Visual style:** Monochrome SF Symbols + subtle ambient glow tinted from the active album artwork (no rainbow source dots, no tag pills in rows, no dashed boxes).
2. **Separate Spotlight-Style Library Overlay (`560pt` wide, `⌘K` or Library icon):**
   - Keeps full library organization (search, folders, tags, queue) spacious and keyboard-first without bloating the notch.
3. **Zero-Friction Drag & Drop:**
   - **Quick drop:** Immediately saves to `Inbox` and shows a brief confirmation toast (`Added to Inbox`).
   - **Hold 0.5s over notch:** Expands clean folder pills (`Inbox`, `Chill`, `Work`, `DJ Prep`) so users can file directly in one motion when desired.
4. **Shared Anchors & Gestures:**
   - **Notched MacBook:** Flush with hardware notch (`~32pt` tall, artwork left wing + visualizer right wing).
   - **Non-Notch / External Display:** Top-center floating pill (`~180×30pt`).
   - **Gestures:** Two-finger trackpad swipe left/right to skip, horizontal drag along bottom edge to scrub, detachable floating mini-player mode.
