# Security Policy

## Supported Versions

| Version | Supported |
|---|---|
| `2.x` (Beta) | Yes |
| `1.x` | No |

## Plugin Sandbox Model

NotchThing plugins are **pure ES2022 JavaScript** evaluated in isolated `JavaScriptCore` sandboxes — zero native `.dylib` binaries are ever loaded.

- **Explicit Capabilities:** Plugins only gain access to `network`, `notifications`, `files`, `clipboard`, `calendar`, or `mcp` after explicit user approval.
- **Domain Allowlists:** `ctx.fetch()` can be restricted to `manifest.allowedDomains[]`.
- **Keychain Secrets:** Preferences with `type: "secret"` are stored in macOS Keychain (`com.notchthing.plugin.<id>`), never in plaintext JSON.
- **Supply-Chain Integrity:** Community plugin downloads verify `SHA-256` checksums against `notchthing-registry`.

## Reporting a Vulnerability

Please **do not** open a public GitHub issue for security vulnerabilities. Instead, report privately via **GitHub Security Advisories** on this repository or email `doclap.software@gmail.com`. We aim to acknowledge reports within 48 hours.
