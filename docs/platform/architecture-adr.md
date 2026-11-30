# ADR-001: NotchThing Plugin Runtime & Security Architecture

**Status:** Accepted
**Date:** 2026-11-30
**Decision Makers:** Khoi Nguyen (Founder)

---

## 1. Context

NotchThing v1 is a signed, Apple-notarized Swift/SwiftUI macOS app focused on music stashing and playback. For v2, NotchThing is expanding into a feature-agnostic notch platform where community developers can author plugins and users can install them from a public GitHub-backed registry (`jamesng-minhkhoi/notchthing-registry`).

Constraints:
1. **Apple Notarization & Hardened Runtime:** Loading unsigned third-party native binaries (`.dylib`/`.bundle`) violates Hardened Runtime library validation and breaks notarization.
2. **Zero Runtime Dependencies on User Macs:** Users must not need Node.js, Python, or Xcode installed to run community plugins.
3. **Battery & Memory Discipline:** Disabled plugins must consume `0%` CPU/RAM; active plugins must not cause SwiftUI main-thread hitching or high wakeups.
4. **Visual Craft Consistency:** Every plugin must inherit NotchThing's Apple Hardware Ear geometry, SF Pro/Mono typography, and fluid spring animations.

---

## 2. Decision

We will embed **Apple's native `JavaScriptCore` (`JSContext` / `JSVirtualMachine`)** directly inside `NotchThing Core` as the plugin execution engine, paired with a **Declarative `NotchNode` SwiftUI Renderer**.

### Architecture Overview

```text
┌────────────────────────────────────────────────────────────────┐
│                     NotchThing Core (Swift)                    │
│                                                                │
│  ┌──────────────────┐   ┌──────────────────┐   ┌────────────┐ │
│  │ NotchPanelShell  │   │ SmartDropRouter  │   │ Local MCP  │ │
│  │ (Collapsed Slots │   │ (UTType ->       │   │ & IPC      │ │
│  │  + Top Pill Bar) │   │  Plugin Handler) │   │ Bridge     │ │
│  └────────┬─────────┘   └────────┬─────────┘   └─────┬──────┘ │
│           │                      │                   │        │
│           ▼                      ▼                   ▼        │
│  ┌──────────────────────────────────────────────────────────┐ │
│  │          NotchPluginRegistry & PermissionGate            │ │
│  │  • Built-in Native Swift Plugins (@notchthing/music)     │ │
│  │  • Sandboxed JS Plugins (1 isolated JSVirtualMachine ea) │ │
│  └──────────────────────────┬───────────────────────────────┘ │
│                             │ NotchNode JSON Tree             │
│                             ▼                                 │
│  ┌──────────────────────────────────────────────────────────┐ │
│  │            NotchNodeRenderer (Native SwiftUI)            │ │
│  └──────────────────────────────────────────────────────────┘ │
└────────────────────────────────────────────────────────────────┘
```

---

## 3. Key Technical Safeguards

1. **Per-Plugin `JSVirtualMachine` Isolation:**
   - Each enabled JS plugin runs on its own background serial `DispatchQueue` with its own `JSVirtualMachine`.
   - A hung or throwing plugin cannot freeze the macOS UI thread or crash another plugin.
   - Execution timeout watchdog (`500ms` per render/action tick) auto-suspends misbehaving plugins and surfaces a non-intrusive error badge.
2. **Zero Implicit OS Access:**
   - `JSContext` exposes **no** filesystem, shell, or network APIs by default.
   - Host bridge functions (`host.fetch`, `host.notify`, `host.clipboard`, `host.storage`) are injected **only** if the corresponding capability is declared in `manifest.json` AND explicitly approved by the user in `PluginPermissionStore`.
3. **SHA-256 Integrity Verification:**
   - `PluginInstaller` verifies the downloaded bundle's SHA-256 hash against `registry.json` before extracting to `~/Library/Application Support/NotchThing/Plugins/<id>/`.
4. **Native-Swift Escape Hatch for Core Media:**
   - The `NotchPlugin` Swift protocol supports both `NativeSwiftPlugin` (used by `@notchthing/music` for `AVFoundation` / `WKWebView` streaming & low-level audio) and `JavaScriptPlugin` (used by all community and declarative first-party plugins). Both share the exact same Collapsed Slot, Top Pill Bar, Drop Router, and Settings lifecycle.

---

## 4. Consequences

- **Positive:** 100% Apple Notarization-safe; `<5ms` JS render cycles; zero external runtime required on user Macs; community developers use standard TypeScript + npm (`@notchthing/sdk`); consistent Apple-grade UI across all plugins.
- **Trade-off:** Community plugins cannot render arbitrary custom Metal shaders or raw `NSView` hierarchies; they compose from the versioned `NotchNode` primitive catalog (which we can expand cleanly over time, just like Raycast's UI components).
