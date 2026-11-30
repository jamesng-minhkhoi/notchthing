# NotchThing v2 — Platform Vision & Product Requirements Document (PRD)

**Status:** LOCKED (Design Baseline)
**Vision:** Turn **NotchThing** into **the Raycast / Obsidian of the MacBook Notch** — a feature-agnostic, Apple-notarized native macOS notch host powered by a standardized TypeScript Plugin SDK, an open GitHub-backed Registry, and a built-in Local MCP Bridge.

---

## 1. Strategic Positioning & Competitive Moat

Every existing macOS notch utility (**NotchOwl**, **NotchNook**, **Boring.Notch**, **Alcove**, **DynamicLake**) is a **closed monolith** with fixed features:
- Users are forced to pay CPU/battery overhead for modules they never use.
- Developers cannot extend the notch with custom workflows (CI status, AI agent progress, custom timers, internal tools).

**NotchThing's Moat:**
1. **Zero Mandatory Built-In Features:** Every capability — including **Music Stash**, Focus Timer, File Shelf, and AI Agent Monitor — is an optional, installable/removable plugin. Disabled plugins consume **0% CPU and 0 MB RAM**.
2. **Raycast-Style Declarative TS/JS Runtime:** Developers write TypeScript (`@notchthing/sdk`) compiled to `plugin.js` + `manifest.json`, rendered natively in SwiftUI via macOS `JavaScriptCore` — **zero Xcode required**, **100% Apple Notarization-safe**, and **guaranteed Apple Hardware Ear craft**.
3. **Obsidian-Style Open Registry (`jamesng-minhkhoi/notchthing-registry`):** Zero-infra GitHub JSON directory + 1-click install inside NotchThing Settings (`Settings → Plugins`) + web directory (`/plugins` with `notchthing://install/<id>` deep links).
4. **Built-in Local MCP + IPC Bridge:** Claude Code, Codex, Cursor, and CLI scripts can push live progress, timers, or completion alerts straight into any notch plugin.

---

## 2. Core User Experience (NotchOwl-Inspired + Maximum Configurability)

### 2.1 Collapsed Notch (Maximum User Configuration)
Users control exactly what appears flanking the MacBook camera lens via **Settings → Appearance → Collapsed Slots**:
- **Smart Priority Split *(Default)*:** Left ear shows the primary visual (e.g., active album cover or plugin icon); right ear automatically surfaces the highest-priority active metric based on a user-reorderable priority stack (`Meeting → AI Agent → Focus Timer → Music Equalizer`).
- **User-Pinned Slots:** Power users explicitly lock which plugin owns the **Left Ear** and **Right Ear** (predictable, never shifts).
- **Auto-Cycle Carousel:** Smoothly cross-fades across all active plugins on a configurable interval (`2.5s`–`5s`).

### 2.2 Expanded Notch HUD (NotchOwl Calm Pill Bar)
- Hovering (or pressing `⌥N`) expands the concave-ear HUD smoothly.
- **Top Pill Switcher:** Sleek `26px` horizontal pill strip (`matchedGeometryEffect`) displaying only the user's enabled plugins (e.g., `♪ Music · ⏱ Focus · 📎 Shelf · ✦ Agent · +`).
- **⌘K Spotlight Integration:** Quick-switch active plugins, run plugin commands, or search items across plugins.

### 2.3 Unified Smart Drop Router
When a user drags any item toward the top bezel, NotchThing Core inspects the UTType / payload and routes it to the matching enabled plugin declared in `manifest.json` (`dropTypes`):
- `drop:url` (YouTube / Spotify / SoundCloud) → **Music Stash**
- `drop:file` (PDF / Image / Archive) → **File Shelf**
- `drop:text` (Snippets / Links) → **Quick Notes**
- If multiple plugins claim the same type, the user picks the default handler in Settings (or drops onto a specific tab).

### 2.4 In-App Plugin Store, Deep Links & Permission Gate
- Lives inside **NotchThing Settings → Plugins** (`Browse Registry` / `Installed` tabs, search, capability badges, 1-click Install / Enable / Disable / Uninstall).
- Every plugin declares explicit capabilities in `manifest.json` (`network`, `files`, `calendar`, `clipboard`, `notifications`, `dropTypes`, `mcp`). Installing displays a clean permission sheet for user approval.
- **Deep-Link Installer (`notchthing://install/<plugin-id>`):** Clicking Install on the website `/plugins` directory launches NotchThing, opens Settings → Plugins, and **always displays the Permission Approval Sheet** before enabling any remote or community plugin.

### 2.5 v2.1 Core UX Polish (Locked)
- **Single-Screen Split Onboarding (`680×440`):** Left column lets users toggle which plugins live in their notch (`Music Stash`, `Focus Timer`, `File Shelf`, `AI Agent Monitor`); right column shows a live miniature notch updating in real time.
- **Native File Shelf Thumbnail Tile Row (`56×56`):** Real macOS file/image thumbnails (`NSImage` / `NSWorkspace.icon(forFile:)`) rendered in a horizontal tile strip with native **drag-out** (`NSItemProvider(contentsOf: url)`) into Slack, Mail, or Finder + hover `×` remove.
- **Sparkle 2 Auto-Updates:** EdDSA-signed `appcast.xml` feed with quiet 24h background checks + manual **Check for Updates…** in Menu Bar & Settings.
- **Native macOS Quit Shortcut (`⌘Q`):** Even as an accessory menu-bar app (`NSApp.setActivationPolicy(.accessory)`), pressing **`⌘Q`** while any NotchThing window (Notch HUD, Settings, Spotlight, or Onboarding) is focused must immediately terminate the app cleanly.

---

## 3. SDK-First Phased Engineering Roadmap

### Phase 1 — Plugin Runtime, SDK & Registry Foundation *(First Priority)*
1. **Swift Plugin Host (`NotchPluginHost`):** Embed `JavaScriptCore` sandbox, `manifest.json` validator, permission gate, and `NotchNode` → SwiftUI native primitive renderer.
2. **TypeScript SDK (`packages/sdk` → `@notchthing/sdk`):** Typed `definePlugin(...)` API, JSX/builder primitives, CLI bundler (`plugin.js` + `manifest.json`), and starter template.
3. **Local MCP + HTTP/IPC Bridge:** Local loopback (`127.0.0.1`) + stdio MCP server allowing AI agents & CLI tools to call plugin `onMCP` handlers.
4. **Open Registry Repo (`jamesng-minhkhoi/notchthing-registry`):** `registry.json` schema + GitHub Action validation + sample official plugins.

### Phase 2 — Multi-Plugin Notch HUD & Proof-of-Concept Plugins
1. **Multi-Plugin Notch Shell:** Collapsed Slot Engine (Smart Priority / Pinned / Auto-Cycle), NotchOwl-style Top Pill Switcher, Smart Drop Router.
2. **First-Party Plugins Built on the SDK:**
   - `focus-timer` (Pomodoro countdown in collapsed ear + quick controls)
   - `agent-monitor` (Live Claude Code / Codex / CI progress via Local MCP)
   - `file-shelf` (Drag-in & drag-out temporary file tray)
   - `calendar` & `quick-notes`
3. **Music Bridge:** Expose the existing native Swift `Music` engine as the flagship built-in plugin (`@notchthing/music`) inside the same Top Pill Switcher & Drop Router.

### Phase 3 — In-App Plugin Store & Web Directory
1. **Settings → Plugins Store:** Fetch `registry.json` from `notchthing-registry`, download `manifest.json` + `plugin.js` from plugin GitHub Releases, verify SHA-256 digest, enforce permissions, and hot-reload without restarting NotchThing.
2. **Website `/plugins` Directory (`apps/web`):** Public searchable plugin catalog with `notchthing://install/<plugin-id>` deep links and developer documentation.
