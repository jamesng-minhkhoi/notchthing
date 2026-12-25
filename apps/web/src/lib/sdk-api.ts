import { LATEST_VERSION } from "./constants";

export type SdkCategory = "all" | "layout" | "display" | "interactive" | "data" | "context" | "manifest";

export interface SdkApiItem {
  category: Exclude<SdkCategory, "all">;
  signature: string;
  description: string;
  permission?: string;
  badge?: string;
  note?: string;
}

const currentBadge = `v${LATEST_VERSION}`;

export const SDK_API_ITEMS: SdkApiItem[] = [
  { category: "layout", signature: "ui.hstack(opts, children) / ui.vstack(opts, children)", description: "Native HStack / VStack with spacing, align ('leading' | 'center' | 'trailing'), padding, and optional motion ('silk' | 'snappy' | 'none'). Inherits macOS Sequoia Silk (0.52s + 2px blur) by default.", badge: currentBadge },
  { category: "layout", signature: "ui.grid({ columns, spacing }, children)", description: "Multi-column grid rendered via nested VStack + HStack rows (safe in borderless NSHostingView)." },
  { category: "layout", signature: "ui.scroll({ axis, maxHeight }, children)", description: "Horizontal or vertical native ScrollView capped to maxHeight." },
  { category: "layout", signature: "ui.spacer(minLength?)", description: "Flexible SwiftUI Spacer(). Pass ui.spacer(0) as a safe no-op placeholder instead of null." },
  { category: "display", signature: "ui.text(value, { size, weight, color, mono, lines })", description: "Sizes: xs (11pt), sm (12.5pt), md (14pt), lg (18pt), xl (26pt), hero (44pt). mono: true enables tabular rolling digits." },
  { category: "display", signature: "ui.icon(sfSymbol, { color, size, tiled? })", description: "SF Symbol glyph. Set tiled: true to frame inside a tinted squircle icon tile." },
  { category: "display", signature: "ui.brand(name, { tiled?, color, size })", description: "Vector marks: 'antigravity' | 'claude' | 'codex' | 'cursor' | 'opencode' | 'pi' | 'generic'.", badge: currentBadge },
  { category: "display", signature: "ui.status(kind, { size })", description: "Animated status glyphs: 'orbit' | 'dots' | 'sonar' | 'check' | 'check_muted'." },
  { category: "display", signature: "ui.badge(label, { color, pulse }) / ui.waveform(active, color)", description: "Single-line status pill with optional pulse dot, and 4-bar Apple Green equalizer." },
  { category: "display", signature: "ui.ring(0..1, { size, label, color }) / ui.ruler(0..1, { ticks })", description: "Circular OLED countdown ring and Watch-style horizontal dial (ticks clamped 12..61)." },
  { category: "display", signature: "ui.image(src, { size, radius }) / ui.progress(0..1, { color })", description: "Rounded AsyncImage thumbnail and display-only capsule progress bar (use ui.slider for scrubbing)." },
  { category: "interactive", signature: "ui.orb({ icon, label, variant, actionId, payload })", description: "Single options object. Variants: 'neutral' | 'amber' | 'amber_solid'." },
  { category: "interactive", signature: "ui.button({ label, icon, style, color, size, active, disabled, menuItems, a11yLabel })", description: "13 styles: primary, ghost, subtle, destructive, check, orb, orb_amber, orb_amber_solid, text_active, text_muted, icon_halo (spins arrow.clockwise / bursts checkmark), chip, chip_active; optional menuItems renders a native macOS dropdown Menu.", badge: currentBadge },
  { category: "interactive", signature: "ui.segmented([{ label, actionId, active }])", description: "Compact 2-way capsule switch (e.g. Shelf | Clipboard)." },
  { category: "interactive", signature: "ui.slider / ui.toggle / ui.input / ui.dropzone", description: "Interactive slider, native macOS switch, text input (onSubmit reads ctx.state.draft), and drop target visual." },
  { category: "data", signature: "ui.hoverRow({ content, trailing, actions, tapActionId, tapPayload, detail, contextMenu })", description: "Borderless visionOS Fluid Float row with 3px blur-dissolve hover actions, optional tap highlight (when interactive), inline detail accordion, and right-click contextMenu.", badge: currentBadge },
  { category: "data", signature: "ui.heatmap(cells, { rows, color, cellSize, spacing, todayIndex, cellLabels })", description: "Column-major activity grid (auto-fits 26-week columns when >=14 cols; negative values render invisible future slots) with diagonal bloom & hover tooltips.", badge: "v2.4.3" },
  { category: "data", signature: "ui.pager(count, activeIndex, { dotColors, actionId })", description: "Pill-elongating dot pager with per-dot tint and tap-to-jump.", badge: "v2.4.3" },
  { category: "data", signature: "ui.mosaic(items, opts) / ui.deck(items, activeIndex, opts)", description: "Visual-first Mosaic (columns, default 2; 4 items on a card, every item on the open page, which scrolls) and Stacked Deck with thumbnails, pins, and native drag-out. Set selected: true on the item your onKeyDown acts on to draw a ring around it.", badge: "v2.4.1" },
  { category: "data", signature: "ui.fileTiles(files, { removeActionId, clearActionId })", description: "Native macOS NSItemProvider drag-out file thumbnail shelf.", badge: "v2.4.0" },
  { category: "context", signature: "renderCollapsed(state, ctx) → { left, right, priority, accentColor, live, summary }", description: "The closed notch. Set live: true only while something is going on (a running timer, a working agent): it then replaces the music bars and keeps a dimmed or hidden notch visible. summary is one short line for the small Overview grid.", badge: "v2.6.0" },
  { category: "context", signature: "ctx.storage.{ get, set, delete } & ctx.preferences", description: "Per-plugin JSON persistence in Application Support/NotchThing/PluginData/<id>.json + user preferences ('secret' prefs stored in macOS Keychain)." },
  { category: "context", signature: "ctx.notes.{ list, create, open, delete }", description: "Async two-way Apple Notes bridge via osascript (list clamped 1..20, each note with a snippet and its full text; returns needsPermission: true on macOS -1743).", permission: "notes", badge: "v2.4.1" },
  { category: "context", signature: "ctx.files.{ open, quickLook, share }", description: "Open in Finder, native Quick Look (QLPreviewPanel), and AirDrop/macOS Share sheet.", permission: "files", badge: "v2.4.1" },
  { category: "context", signature: "ctx.clipboard.{ readText, writeText, pasteToActiveApp }", description: "Read/write pasteboard text. pasteToActiveApp(text) synthesizes ⌘V and also requires macOS Accessibility (AXIsProcessTrusted).", permission: "clipboard", badge: "v2.4.1" },
  { category: "context", signature: "ctx.fetch(url, { method, headers, body }) & ctx.openURL(url)", description: "Async HTTP fetch (8s timeout, returns { ok, status, body } string; enforces manifest.allowedDomains) & http/https openURL.", permission: "network" },
  { category: "context", signature: "ctx.notify(title, body) & ctx.log(message)", description: "Displays an in-HUD toast banner and streams logs to the 80-entry buffer in Settings → Advanced." },
  { category: "context", signature: "onEvent(name, payload, ctx) & onKeyDown(key, ctx)", description: "Events: 'telemetry' (2s CPU/RAM/Net/Disk/Power/Thermal/Fans), 'processes' (3s diffed), 'usage' (120s diffed; accounts with plan, sessions and limits[]), 'hud:open', 'clipboard:change' (1.2s), 'system:sleep', 'system:wake'. Keys: 'space', 'enter', 'arrowLeft', 'arrowRight', 'delete' (⌘⌫).", badge: "v2.5.0" },
  { category: "manifest", signature: "manifest.processMatch[] & pref 'watchedProcesses'", description: "Required for 'processes' events to fire; word-boundary regex filtering out OS/Chrome/Electron helper daemons.", permission: "processes" },
  { category: "manifest", signature: "action 'open_options' & 'refresh_usage'", description: "Reserved action ids the host also handles: 'open_options' opens your plugin's options in Settings; 'refresh_usage' rescans AI accounts now (needs 'processes')." },
  { category: "manifest", signature: "toggle preference 'liveLimits'", description: "When the person turns it on, the host adds a Claude Code status line that keeps the 5-hour and weekly limits in 'usage' current. Turning it off removes it.", permission: "processes" },
  { category: "manifest", signature: "manifest.commands[] & action 'command:<id>'", description: "Declares global/local keyboard shortcuts (e.g. 'option+command+n') that open the plugin tab and invoke onAction('command:<id>')." },
  { category: "manifest", signature: "manifest.mcpTools[] & onMCP(toolName, args, ctx)", description: "Registers tools on Local MCP (127.0.0.1:41920/mcp). Supports initialize, tools/list, and tools/call.", permission: "mcp" },
];
