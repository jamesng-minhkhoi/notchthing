export const SITE_NAME = "NotchThing";
export const GITHUB_URL = "https://github.com/jamesng-minhkhoi/notchthing";

/**
 * Paid styles. Nothing about buying shows anywhere on the site until this is set (docs/styles.md),
 * so the site never advertises something people can't buy yet.
 */
export const STYLES_CHECKOUT_URL = process.env.NEXT_PUBLIC_STYLES_CHECKOUT_URL ?? "";
export const STYLES_ON_SALE = STYLES_CHECKOUT_URL.startsWith("https://");

export const GITHUB_ISSUES_URL = `${GITHUB_URL}/issues`;
export const LATEST_VERSION = "2.6.1";
export const GITHUB_RELEASES_URL = `${GITHUB_URL}/releases`;
export const LATEST_RELEASE_URL = `${GITHUB_URL}/releases/latest`;
export const DMG_DIRECT_URL = `${GITHUB_URL}/releases/download/v${LATEST_VERSION}/NotchThing-${LATEST_VERSION}-arm64.dmg`;

export interface DemoTrack {
  id: string;
  title: string;
  artist: string;
  source: "YouTube" | "Spotify" | "SoundCloud" | "Local";
  folder: "Inbox" | "Focus" | "Chill";
  durationSeconds: number;
  durationLabel: string;
  cover: string;
  tags: string[];
  chords: number[][];
}

export const DEMO_TRACKS: DemoTrack[] = [
  {
    id: "t1",
    title: "a little reason to be happy",
    artist: "Sailence",
    source: "YouTube",
    folder: "Inbox",
    durationSeconds: 4483,
    durationLabel: "74:43",
    cover: "/covers/sailence-happy.jpg",
    tags: ["lofi", "focus", "youtube"],
    chords: [
      [261.63, 329.63, 392.0, 493.88],
      [220.0, 261.63, 329.63, 392.0],
      [174.61, 220.0, 261.63, 329.63],
      [196.0, 246.94, 293.66, 392.0],
    ],
  },
  {
    id: "t2",
    title: "1 A.M Study Session — lofi hip hop",
    artist: "Lofi Girl",
    source: "YouTube",
    folder: "Focus",
    durationSeconds: 3674,
    durationLabel: "61:14",
    cover: "/covers/lofi-study.jpg",
    tags: ["lofi", "study", "youtube"],
    chords: [
      [293.66, 349.23, 440.0, 523.25],
      [246.94, 293.66, 392.0, 493.88],
      [261.63, 329.63, 392.0, 493.88],
      [220.0, 261.63, 329.63, 440.0],
    ],
  },
  {
    id: "t3",
    title: "synthwave radio — beats to chill",
    artist: "Lofi Girl",
    source: "YouTube",
    folder: "Chill",
    durationSeconds: 2940,
    durationLabel: "49:00",
    cover: "/covers/synthwave-night.jpg",
    tags: ["synthwave", "night", "youtube"],
    chords: [
      [233.08, 293.66, 349.23, 440.0],
      [196.0, 233.08, 293.66, 349.23],
      [174.61, 220.0, 261.63, 349.23],
      [261.63, 311.13, 392.0, 466.16],
    ],
  },
  {
    id: "t4",
    title: "Chillhop Radio — jazzy lofi beats",
    artist: "Chillhop Music",
    source: "YouTube",
    folder: "Focus",
    durationSeconds: 5120,
    durationLabel: "85:20",
    cover: "/covers/chillhop-jazz.jpg",
    tags: ["jazz", "chillhop", "focus"],
    chords: [
      [261.63, 329.63, 392.0, 493.88],
      [196.0, 246.94, 293.66, 392.0],
    ],
  },
];

export const KEYBOARD_SHORTCUTS = [
  { keys: "⌘K", label: "Open Spotlight library" },
  { keys: "⌘⇧V", label: "Quick-stash clipboard link" },
  { keys: "⌘,", label: "Open Appearance settings" },
  { keys: "↵", label: "Play selected track" },
  { keys: "⌘↵", label: "Open original source URL" },
  { keys: "⇄", label: "Drag handle to reorder queue" },
] as const;

export const FAQ_ITEMS = [
  {
    q: "Does NotchThing work on Macs without a notch?",
    a: "Yes. NotchThing automatically switches to a clean Floating Pill on external monitors or non-notch Macs, and you can pin it left, center, or right in Settings.",
  },
  {
    q: "Where is my music library stored?",
    a: "100% locally in a plain JSON file inside your Mac's Application Support folder. No account, no cloud sync, no telemetry, and you can export JSON or M3U anytime.",
  },
  {
    q: "Is NotchThing signed and notarized by Apple?",
    a: "Yes. Official releases are signed with an Apple Developer ID certificate and notarized by Apple, so macOS opens NotchThing cleanly with zero Gatekeeper warnings.",
  },
  {
    q: "Does it record system audio or require permissions?",
    a: "No. NotchThing never asks for Screen Recording or System Audio permissions. It plays directly via native macOS audio and lightweight embedded players.",
  },
  {
    q: "What links and audio files are supported?",
    a: "Drop or paste YouTube, Spotify, or SoundCloud links, or drag local MP3, M4A, WAV, FLAC, and AIFF files straight from Finder into the notch.",
  },
  {
    q: "Is it really free?",
    a: STYLES_ON_SALE
      ? "Yes. The app, every plugin and every setting are free and open source. The only thing you can buy is Styles: $9 once for extra looks."
      : "Yes. NotchThing is free and open source for macOS 14.2+ on Apple Silicon Macs.",
  },
] as const;

export const CHANGELOG_ENTRIES = [
  {
    version: "v2.6.1",
    date: "December 2026",
    title: "Steadier Music",
    highlights: [
      "Audio files opened with NotchThing now land in your library. Before, they were ignored.",
      "Pausing and playing SoundCloud quickly no longer jams the player, and a song paused while it loads stays paused.",
      "Agents finds your running AI tools with less work for your Mac.",
    ],
  },
  {
    version: "v2.6.0",
    date: "December 2026",
    title: "Everything Has a Place",
    highlights: [
      "Everything you drop has a place: songs go to your library, links, text and files go to Pocket, and the notch says which before you let go.",
      "Control Music and Spotify from the notch while they play. SoundCloud shows real progress and can be scrubbed.",
      "Songs that fail offer Try again or Locate…, the sleep timer shows the time left, and you choose what happens when a song ends.",
      "⌘⌫ removes a song, Undo puts it back where it was, and taking a song off Up Next keeps it in your library.",
      "Agents is one list, with your plan and Claude's 5-hour and weekly limits.",
      "The notch stays open while you type, and a running timer or working agent shows beside your music.",
      "Notes, timers and Pocket items are no longer lost, and Clock, Habits, Notes and Pocket show more at a glance.",
      "Settings no longer reopens at full screen height. Glow accent, Shell style, and the player's pin and collapse buttons are gone.",
    ],
  },
  {
    version: "v2.5.4",
    date: "December 2026",
    title: "Quieter & Better Fitting",
    highlights: [
      "Spinners, music bars and the running timer looked small but kept your Mac busy. They now use almost no CPU.",
      "Tall plugin pages scroll. Before, items at the bottom of Pocket could be cut off.",
      "On MacBooks with a notch, the closed bar hugs the camera instead of stretching across the menu bar.",
      "World Clock shows both of your cities in Overview.",
    ],
  },
  {
    version: "v2.5.3",
    date: "December 2026",
    title: "Lighter & More Consistent",
    highlights: [
      "Live numbers still roll, but use far less CPU, and memory no longer climbs while the notch is open.",
      "When a plugin fails, the notch now shows the error and a Reload button instead of \"Idle\".",
      "Messages such as \"Focus Complete\" no longer say \"Playing now\", and an open Overview keeps its width while one shows.",
      "Blue, purple, amber and red look the same everywhere, the Overview glow follows the plugin colour, and small text is easier to read.",
    ],
  },
  {
    version: "v2.5.2",
    date: "December 2026",
    title: "Menu Bar Identity",
    highlights: [
      "The menu bar menu now opens with your NotchThing icon, its name and a live update status. Click it to go straight to Updates in Settings.",
      "Cleaner menu: shortcuts show only in the shortcut column, and Quit NotchThing sits on its own.",
    ],
  },
  {
    version: "v2.5.1",
    date: "December 2026",
    title: "Plugin Data Fix & Settings Polish",
    highlights: [
      "Fixed: plugin lists (File Shelf items, habits, notes) were not saved, so they disappeared when NotchThing restarted or updated. They are now kept across restarts.",
      "Settings preview no longer jumps: the notch stays at the top edge and resizes smoothly between panes.",
      "Settings wallpaper grain now matches the website.",
    ],
  },
  {
    version: "v2.5.0",
    date: "December 2026",
    title: "System Telemetry Capability & Registry UX",
    highlights: [
      "Added generic `telemetry` host capability streaming CPU, GPU, memory, network, disk, battery, thermal, and read-only SMC fan readings to authorized plugins.",
      "Add Plugin now defaults to the official NotchThing Registry and resolves GitHub registry URLs directly.",
      "Disabled plugins are cleanly hidden and deactivated across all HUD surfaces, with Overview card hover outline polish.",
    ],
  },
  {
    version: "v2.4.10",
    date: "December 2026",
    title: "Settings Click Fix & New Menu Bar Icon",
    highlights: [
      "Fixed: Get plugins, switches and menus next to the Settings preview ignored clicks. The same fix covers the welcome guide and the 2.4.9 sidebar issue.",
      "New menu bar icon drawn from the app icon.",
      "Settings › Updates shows your chosen app icon; search “icon” to find the App Icon picker.",
    ],
  },
  {
    version: "v2.4.9",
    date: "December 2026",
    title: "Settings Sidebar, Resizable Window & New Welcome",
    highlights: [
      "Settings has a labelled sidebar with search, and a live preview beside every pane.",
      "Resize or minimize the Settings window; it remembers its size.",
      "Fixed: clicking a Settings section right after the notch opened did nothing.",
      "New welcome guide: set up plugins and notch shape, then a short tour of the notch.",
      "Choose your app icon in Settings › Appearance.",
    ],
  },
  {
    version: "v2.4.8",
    date: "December 2026",
    title: "Redesigned Settings & New App Icon",
    highlights: [
      "Redesigned Settings window: warm dark palette, an icon rail with search, and a live preview of your notch on your wallpaper.",
      "Drag a plugin onto the notch preview to pin it left or right, or use each plugin's placement menu.",
      "New \"Plugin Faces\" app icon.",
    ],
  },
  {
    version: "v2.4.7",
    date: "December 2026",
    title: "Two-Finger Swipe Overview Paging & Plugin Polish",
    highlights: [
      "Two-finger trackpad swipe now pages the Overview: cards follow your fingers and settle on the next page, with clickable page dots instead of arrow buttons.",
      "The \"Two-finger swipe to skip\" setting now really skips tracks on a trackpad swipe in the player.",
      "Steadier heatmap hover, Agents account moved to row 2, new plugin context menus, and a confirm step before deleting a habit.",
    ],
  },
  {
    version: "v2.4.6",
    date: "December 2026",
    title: "Horizontal Hub Offset, Hover Trigger Zone & Hardened Sandbox/Sparkle Updates",
    highlights: [
      "Added configurable Horizontal Hub Offset and Hover Trigger Zone controls in Settings → Behavior & Displays so you can fine-tune notch/pill positioning and hover sensitivity.",
      "Aligned collapsed and expanded HUD outlines and moved the Equalizer toggle cleanly into Music Stash Options.",
      "Hardened plugin sandbox and Local MCP server, fixed Sparkle 2 appcast evaluation & update reliability, and improved concurrency, audio playback, and HUD stability.",
    ],
  },
  {
    version: "v2.4.5",
    date: "December 2026",
    title: "Sequoia Silk Motion, Zero-Gatekeeping Community Plugins & 1:1 MacBook HUD Landing",
    highlights: [
      "Enabled zero-gatekeeping community plugin installs via notchthing://install/... deep links, drag-and-drop/file picker in Settings, and a permission consent sheet with origin & sandboxed badges.",
      "Adopted macOS Sequoia Silk default transitions across the native Notch HUD and added an optional SDK motion preset (silk | snappy | none) for plugins.",
      "Redesigned the open-platform landing page with an interactive 1:1 MacBook HUD morph showcase, dynamic /plugins loader, and auto-resolving latest GitHub release downloads on / and /download.",
      "Synced developer documentation, visual architecture diagrams, JSON schemas (manifest & NotchNode), and agentic endpoints (/llms.txt, /llms-full.txt, /docs.md) with Host v2.4.5 capabilities.",
    ],
  },
  {
    version: "v2.4.4",
    date: "December 2026",
    title: "Kinetic Quick Notes, Audited AI Brand Icons & Unified Row Transitions",
    highlights: [
      "Audited all 6 AI brand icons in Agent Monitor to bare tinted official vectors: Google Antigravity levitating arch (major Google Blue with reference top gradient), Claude Code 12-ray starburst, OpenAI Codex 6-petal interwoven blossom, Cursor 3D faceted cube, OpenCode geometric block O, and Pi.",
      "Upgraded Quick Notes with a cleaner Overview card (removed redundant Apple Notes label) and in-place kinetic button states (Add -> Saving -> Saved, spinning Sync -> checkmark burst, and in-place Copy feedback).",
      "Refined hover and expanded rows across Agent Monitor and Quick Notes to pure borderless surface fills with unified inline detail accordions (PID/CPU/status strip) and full-width flush 26-week Activity heatmaps.",
      "Removed duplicate Copied banner in Agent Monitor Activity view and wired real async Syncing -> Synced feedback on Refresh.",
    ],
  },
  {
    version: "v2.4.3",
    date: "December 2026",
    title: "Redesigned Settings, 43% Lower YouTube RAM & 26-Week Activity Heatmaps",
    highlights: [
      "Redesigned macOS Settings with an Obsidian Sequoia shell, pinned live Appearance preview, native floating notch-slot popovers, consistent Plugins terminology, and a dedicated Updates tab with inline appcast checking and 1-click Sparkle 2 install.",
      "Optimized Music Stash YouTube playback memory by 43% (-205 MB active RAM) via non-persistent WebKit storage, content rule blocking, DOM cleanup, smart quality capping (240p audio-only / 360p video), and automatic WebView teardown when idle.",
      "Upgraded Agent Monitor with real 26-week activity heatmaps across Claude Code, Codex, Cursor, and Antigravity, animated progress bars, and hover-revealed Activity drill-in.",
      "Polished Habit Tracker with centered dot pagination, hover-revealed + button, click-to-dive detail view, and inline habit renaming.",
      "Fixed wide screenshot overflow in Pocket so ultrawide images clip cleanly inside Mosaic and Deck tiles.",
    ],
  },
  {
    version: "v2.4.2",
    date: "December 2026",
    title: "Seamless Plugin Upgrades, Habit Tracker in Settings & Apple Notes Permission Fix",
    highlights: [
      "Fixed Quick Notes showing \"Permission 'notes' denied\" after upgrading from earlier versions — newly added permissions on built-in plugins now auto-approve on upgrade while preserving explicit user revocations.",
      "Fixed Habit Tracker and updated plugin metadata (Pocket, Quick Notes, AI Agent Monitor) disappearing or reverting in Settings when syncing the remote registry.",
      "Bundled first-party plugins now automatically refresh on app updates even when manifest versions stay the same.",
      "Quick Notes error messages now render in amber instead of green.",
    ],
  },
  {
    version: "v2.4.1",
    date: "December 2026",
    title: "Pocket, Apple Notes Sync & Lower CPU",
    highlights: [
      "File Shelf is now Pocket: Shelf and Clipboard History in one place, with a 2x2 Mosaic or Stacked Deck layout, pinning, Quick Look, Share, and captured screenshots.",
      "Quick Notes syncs with the built-in Apple Notes app: create, open, copy, and delete notes from the notch.",
      "New @notchthing/sdk APIs: ui.mosaic, ui.deck, ctx.files (open, Quick Look, Share), ctx.notes, ctx.clipboard.pasteToActiveApp, and HUD onKeyDown.",
      "Lower idle CPU: removed a once-per-second AppleScript poll, cached thumbnails, fixed resource leaks, and cut unnecessary SwiftUI redraws.",
      "Fixes for Settings, onboarding, and slot pinning: per-side pins, manifest gating, and stable ordering.",
    ],
  },
  {
    version: "v2.4.0",
    date: "December 2026",
    title: "Habit Tracker Plugin, SDK v2.1 Primitives & Platform Hardening",
    highlights: [
      "New built-in Habit Tracker plugin with HabitKit-inspired 26-week heatmaps, tinted icon tiles, streaks, quiet 4/4 completion seal, and configurable Cards / Today List / Heatmap Hero layouts.",
      "New @notchthing/sdk primitives: ui.heatmap (with hover date tooltips), ui.pager, ui.fileTiles (native macOS drag-out), and typed ui.button props (color, size, active, disabled, a11yLabel).",
      "100% plugin-agnostic Pocket powered by ui.fileTiles with compact stacked empty state.",
      "AI Agents process scanner fix: word-boundary matching prevents false positives (e.g. spindump / GitHub Desktop) and parses .app paths with spaces cleanly.",
      "Menu bar Quit (⌘Q) fix, 250ms JSC execution budget circuit-breaker, network-permissioned openURL, and mandatory SHA-256 checksum verification for community plugins.",
    ],
  },
  {
    version: "v2.3.1",
    date: "December 2026",
    title: "AI Account Usage & Emails, Monochrome Retina Glyphs & Consumer Settings",
    highlights: [
      "AI Agents now supports a Live | Usage switcher showing each AI tool's local plan tier, 5h/weekly quota bars, and associated account email.",
      "Crisp monochrome Retina vector marks for Antigravity, Claude, Codex, OpenCode, and Pi with configurable Frosted Tiles, Obsidian, and Swiss Hairline styles.",
      "Unified single-container magnetic notch morph, 1:1 Touch Bar drag panning in collapsed and expanded views, and 4-column horizontal pagination in Overview.",
      "Consumer-friendly Notch Apps settings with a live clickable mini MacBook notch preview and streamlined 3-step onboarding.",
      "StandBy Precision Dial for Focus Timer and rolling hero numeric typography across native notch primitives.",
    ],
  },
  {
    version: "v2.3.0",
    date: "December 2026",
    title: "Pro Studio OLED Workspace, Circular Countdown Ring & Global ⌥N Toggle",
    highlights: [
      "Apple-calibrated Pro Studio OLED horizontal columns: concentric 16pt #0C0C0E module cards inside a pure #000000 bezel-fused notch tray.",
      "New generic ui.ring primitive in @notchthing/sdk — Focus Timer now renders a crisp circular Apple Amber countdown ring natively in SwiftUI.",
      "Global ⌥N shortcut to toggle the notch open or closed from any app, plus Esc to collapse.",
      "Generic system:sleep & system:wake plugin events — Focus Timer automatically pauses when your MacBook lid closes.",
      "Apple System Green (#30D158) 4-bar equalizer and glowing progress scrubber in Now Playing.",
    ],
  },
  {
    version: "v2.2.0",
    date: "November 2026",
    title: "Multi-Agent Auto-Detection, 4 Shell Presets & Redesigned Plugin Store",
    highlights: [
      "Zero-config multi-agent detection: passively tracks concurrent Antigravity, Claude Code, Codex, OpenCode, and Aider sessions via the new plugin-agnostic processes capability.",
      "4 user-configurable Notch Shell presets in Settings → Interface: Halo Lumina (reactive aura), Obsidian Precision (NotchOwl), Liquid Glass (macOS Sequoia), and Stealth Mono.",
      "Plugin-driven ambient aura color (Auto from active plugin or manual override) + Adaptive Overview 2-column Bento Grid.",
      "Redesigned Settings → Plugins store with native macOS squircle app icons, toggle switches, shortcut badges, and compact Configure buttons.",
      "Upgraded Focus Timer (15m/25m/45m presets + progress bar) and World Clock (live day/night sun/moon indicators).",
    ],
  },
  {
    version: "v2.1.0",
    date: "November 2026",
    title: "SDK v2.0, Quick Notes & World Clock, Screen-Share Privacy & ⌘Q Quit",
    highlights: [
      "100% Free Public Beta — removed legacy Pro paywall and made every plugin (including Music Stash) completely optional.",
      "Two new SDK v2.0 plugins: Quick Notes (persistent scratchpad with clipboard copy) and World Clock (customizable remote time zones).",
      "SDK v2.0 SOLID runtime: persistent ctx.storage, macOS Keychain secret preferences, auto-generated Configure UI, non-blocking async ctx.fetch, crash circuit breaker, and global plugin shortcuts.",
      "Hide during screen sharing (Zoom, Meet, OBS) and full-screen video enabled by default, plus instant ⌘Q quit support.",
      "File Shelf native drag-out thumbnail tiles, SHA-256 verified community plugin installer, and zero-polling DevPlugins hot-reload.",
    ],
  },
  {
    version: "v2.0.0",
    date: "November 2026",
    title: "Modular Plugin Platform, Local MCP Bridge & Apple Notarization",
    highlights: [
      "Feature-agnostic NotchThing Core with isolated JavaScriptCore plugin runtime and declarative @notchthing/sdk.",
      "NotchOwl-style Top Pill Switcher inside the expanded HUD + Smart Priority, User-Pinned, and Auto-Cycle collapsed notch slots.",
      "Built-in first-party SDK plugins: Focus Timer, AI Agent Monitor (Local MCP), and File Shelf (Smart Drop Router) alongside Music Stash.",
      "Local MCP JSON-RPC 2.0 server (127.0.0.1:41920) for Claude Code, Codex, and Cursor + Settings → Plugins open registry browser.",
      "Performance & battery hardening: zero idle redraws, cached declarative renders, timer coalescing, and automatic WKWebView cleanup.",
      "Signed with Apple Developer ID and Apple-notarized for zero Gatekeeper warnings.",
    ],
  },
  {
    version: "v1.0.0 Beta",
    date: "November 2026",
    title: "Initial Public Beta for macOS 14.2+ (Apple Silicon)",
    highlights: [
      "Apple Hardware Ear concave notch silhouette that melts seamlessly into the MacBook top bezel (plus Floating Pill mode for external displays).",
      "Drag & drop YouTube, Spotify, SoundCloud links, or local audio files (MP3, M4A, WAV, FLAC) directly into your notch.",
      "Centered Spotlight Library (⌘K) with instant search and Liquid Squeeze & Ripple drag-to-reorder across all tabs.",
      "Native SwiftUI Settings with live Collapsed/Expanded preview, geometry sliders, OLED/Glass/Smoked surfaces, and hover timing controls.",
      "Interactive split-column onboarding with real drag-to-notch sample cards.",
      "100% local JSON library with JSON & M3U export and zero audio-capture permission prompts.",
    ],
  },
];
