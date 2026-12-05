# NotchThing web redesign: build brief

The design is locked and approved. Build `apps/web` to match the boards. Make no design decisions: if a board and this brief disagree, the brief wins. If something is still unclear, choose the option with less UI and record it in `docs/web-redesign/NOTES.md`.

## Source of truth

| Need | Where |
|---|---|
| Boards (standalone HTML, open in a browser, inspect exact values) | `docs/web-redesign/boards/<Name>.html` |
| Captures of every board | `docs/web-redesign/cap/<Name>.png` |
| Scene images | `docs/web-redesign/img/{dusk,violet,ember,tide}.jpg` |
| Board list and titles | `docs/web-redesign/boards/manifest.json` |

**Route to board map.** Every desktop board is 1440 wide; every phone board is 390 wide.

| Route | Desktop | Phone |
|---|---|---|
| `/` | `Main`, with its hero replaced by the hero in `OptC` | `MainMobile`, with its hero replaced by `OptCMobile` |
| `/download` | `Download` | (responsive version of `Download`) |
| `/changelog` | `Changelog` | `ChangelogMobile` |
| `/docs` (overview) | `DocsIntent` | `DocsIntentMobile` |
| `/docs/sdk` | `DocsIntentSDK` | (responsive; see the pane pattern below) |
| `/plugins` | `PluginsIntent` | `PluginsIntentMobile` |
| `/plugins?repo=…` and `?registry=…` | `PluginsIntentPasted` (one result column per case) | (stacked) |
| `/privacy` | `PrivacyIntent` | `PrivacyIntentMobile` |
| 404 (`app/not-found.tsx`, new) | `NotFound` | (responsive) |
| Phone menu (the hamburger opens it) | n/a | `MenuMobile` |

Notes on the boards:
- `System` is the token and component sheet.
- `MotionS` is the motion spec; Round 8 (`R8Gaps`, `R8Loader`, `R8Skeleton`, `R8Scroll`) adds the parts it never drew. Its cells loop only to demonstrate the states. **Loops allowed (and only these):** the hero word wheel and the hero notch that turns with it (one shared 2.4s cycle: the notch shows the collapsed render of the plugin the wheel names; hovering the notch holds both, a click or tap moves on; no auto-turn under reduced motion), the hero notch music bars, and bounded pending states (spinner, shimmer, the scene-photo sweep, the page-change line). Every loop stops under reduced motion.

## Tokens (exactly; replace the current light theme)

- **Colours:**
  - `--paper #10120F`, `--panel #1A1B18`, `--raised #22231F`, `--tile #2A2B27`
  - `--ink #ECECEA`, `--muted #9C9F97`, `--body rgba(236,236,234,.62)`, `--dim rgba(236,236,234,.5)` (index rows at rest)
  - `--rule rgba(236,236,234,.09)`, `--accent #F2711C`, `--pill #F5F5F4`
  - The notch is always `#000`.
- **Type:** Inter (already loaded via `next/font`); mono is `ui-monospace, "SF Mono", Menlo`. Text styles:

  | Style | Size / line height | Weight / colour |
  |---|---|---|
  | Docs H1 | 32 (28 on phone) | 400 |
  | H2 | 19 | |
  | Body | 15 / 1.65 | colour `--body`; lead-in phrases in `--ink` |

  Links are underlined. Mono is only for code, versions and metadata.
- **Shape:** radius 16 for cards and scene cards, 14 for rows, 12 for inner elements; pills are fully round. Panels have no border and no shadow; use an `inset 0 0 0 .5px rgba(236,236,234,.08)` hairline at most.
- **Theme:** dark everywhere. Update:
  - `globals.css`, `viewport.themeColor` (→ `#10120F`) and the selection classes in `layout.tsx`;
  - `opengraph-image.tsx` (paper background, ink text);
  - `public/appcast.xml`: never touch.
- **Scene images:** copy them to `public/scenes/*.jpg`, re-encoded to a 1600px-wide JPEG at quality 75 or so with `sips` (no new deps).
  - One scene per page, never repeated: dusk on Home, violet on Docs, ember on Plugins, tide on Privacy.
  - Delete `public/hero-daylight.jpg` if nothing references it.

## Motion (M1 Swap tokens; Round 8 picks extend them)

**Tokens:**
- Label swap: the outgoing label goes up 4px and blurs 2px; the incoming one comes from 4px below with 2px blur. 150ms, `cubic-bezier(.45,0,.55,1)`.
- Buttons resize to fit their new label in 300ms. Press is `scale(.97)`.
- Panes and reveals: `cubic-bezier(.22,1,.36,1)`, 150ms, opacity plus 2px blur plus 4px y.
- Reduced motion: opacity only, with no blur, translate or resize animation.

Use `motion/react` (already a dependency) or CSS. The route content keeps a 120ms opacity fade (`app/template.tsx`), with no blur or scale.

**Round 8 picks (chosen 2026-12-05):**
- **First load:** R8Loader A, Notch wake (`BootCover.tsx`). Once per session; paper plus a closed notch shows after 150ms only if fonts or the hero image are still loading, holds at least 400ms, wakes by 900ms: the notch widens to the hero notch (300ms, swap ease), then the paper fades (300ms) and the hero rise plays.
- **Page change:** R8Loader B, the quiet line (`RouteProgress.tsx`) at every width. A 2px accent line after 150ms of waiting, eases toward 72%, holds at least 400ms, completes in 150ms and fades in 200ms. Prefetched pages show nothing.
- **Scene photos:** R8Skeleton C plus blur-up (`SceneCard.tsx`). Lazy `<img>`; the photo's average tone with a faint 1.8s sweep while loading, then the photo fades in and sharpens from 24px blur over 900ms. On failure the tone stays.
- **Scroll:** R8Scroll B, Lenis (lerp 0.1) on pointer devices; touch stays native. In-page # links glide 1s and land 24px below the top. Off under reduced motion. Overlays (menu, ⌘K results) use `data-lenis-prevent`; the menu stops Lenis while open.
- **R8Gaps rows, all taken:** docs sidebar and On this page links and the footer links ease colour over 150ms (footer: ink 72% to 100%, no underline); Quickstart code tabs slide one highlight (300ms) and cross-fade the code while the frame resizes; the changelog's earlier releases, the phone topic lists and the docs Contents picker open with the FAQ accordion (`ui/Collapse.tsx`) and one turning chevron; the phone menu fades in 150ms with rows rising 30ms apart and closes in 110ms; ⌘K fades its backdrop 150ms, raises the dialog from .97 in 180ms, closes in 120ms, and slides one result highlight; the hero notch music bars bounce on a 600ms loop.
- **Round 9 fixes (2026-12-05):** footer carries the brand mark; the word wheel has no hard clip (top edge fades through a 0.3em mask band; words below soften to blur 2px/4px) and its card no outline; IndexPane rows share one sliding highlight, the pane swaps after the pointer rests 90ms, and leaving the list keeps the last row so its pane is reachable; the docs sidebar lives in `app/docs/layout.tsx` so it stays put while the article fades, and each page's sub-links open and close with the accordion; the paste bar shows focus as a ring on the pill, not a box around the input. The checklist comparison is R9DenseA: title left, each NotchThing line leads with the other apps' line muted under it; the FAQ no longer repeats that comparison (3 questions). The Check button brightens on hover and its arrow nudges 3px.
- **Not built:** sections fading in on scroll.

**Real triggers.** Each control animates only on these:

| Control | Behaviour |
|---|---|
| Copy (any) | Shows "Copied" once `navigator.clipboard.writeText` resolves, holds 1.6s, then reverts. If the write rejects, nothing changes. |
| Download for Mac | A timed 1.4s "Starting download" state, then "Check your Downloads" with a "Didn't start? Try again" link. It never claims "Downloaded". |
| Install (a deep link) | Shows "Opening" until the window `blur`, then "Check NotchThing". If there is no blur within 2.5s, it reverts and shows "Didn't open? Get NotchThing", linking to `/download`. |
| Paste and Check | Pending state while the route loads. The "no manifest" error shakes the field once (300ms). |
| FAQ (Home) | `+` swaps to `×`. The answer grows open; closing is faster than opening. |

## The index plus one pane pattern (Docs overview "How a plugin works", Docs SDK, Plugins "Official", Privacy "Where your data goes")

Build one reusable component, `components/ui/IndexPane.tsx` (name it as you like), using React state. Do not port the boards' CSS `:has()` radio trick.

**Pointer devices.** Gate this layout on `@media (hover: hover) and (pointer: fine)`, not on width.
- The left index holds a short list of rows, optionally grouped under muted headers. The right side holds one pane.
- Hovering a row previews it in the pane. Clicking pins it.
- When the pointer leaves the index, the pane returns to the pinned item. A default item starts pinned (the default is in the board).
- The active row shows `--ink` text, a `rgba(236,236,234,.06)` background and a small arrow; rows at rest use `--dim`.
- The pane swap uses the M1 reveal.
- The pane has a fixed height per instance (taken from the boards) so the page doesn't jump.

**Keyboard and accessibility.**
- The index is a `role="tablist"` with `aria-orientation="vertical"`, or a listbox; pick one and keep it consistent.
- Arrow keys and Tab move focus, and focus previews the item. Enter or Space pins it.
- The pane is `role="tabpanel"` and announces politely.

**Touch (`hover: none`).** The same items render as an accordion: `<details>`/`<summary>` or buttons with `aria-expanded`. Tap opens the item in place, with the board's default item open.

## Page specifics

### Shared

**Header (new, small).** It replaces `MacOSHeaderNotch.tsx` (884 lines; delete it and anything only it uses).
- Logo plus "NotchThing" on the left. On the right: Plugins, Docs, Changelog, GitHub, and the white "Download" pill linking to `/download`.
- The active route is in ink; the others are muted.
- On phones, the Download pill plus a hamburger that opens the `MenuMobile` overlay. The overlay has focus trap, Esc, body scroll lock and close-on-navigate.

**Footer.** Per the boards.

### Home

- The `OptC` hero is a dusk full-bleed photo with a two-tone headline and the word wheel, plus "Download for Mac" and "Browse plugins".
- Then `Main`'s sections, from "Defaults to start with" down: feature grid, install/build cards, checklist and FAQ.
- Port the copy verbatim from the boards.
- Delete the landing components the new home no longer uses: `NotchLanding`, `LandingSections`, `NotchHudStage`, `NotchHudViews`, `MacBookMockup`, `DocsIllustrations`, and others, if nothing else imports them. Check with grep.

### Docs

The docs move from one long page to routes inside one shell: a 210px sidebar, a 158px gap, then a content column about 600px wide. On a phone, the sidebar becomes the "Docs / <Page> ⌄" Contents picker: a button that opens the route list in place.

**Sidebar groups:**

| Group | Item | Route |
|---|---|---|
| (none) | Overview | `/docs` |
| (none) | Quickstart | `/docs/quickstart` |
| Build | manifest.json | `/docs/manifest` |
| Build | SDK primitives | `/docs/sdk` |
| Build | Simulator & testing | `/docs/testing` |
| Ship | Sandbox & permissions | `/docs/permissions` |
| Ship | Local MCP | `/docs/mcp` |
| Ship | Publish | `/docs/publish` |
| Reference | Changelog | `/changelog` |

- Under the active page, its H2s are listed as sub-items behind a thin left rule.
- Only `/docs` and `/docs/sdk` are drawn. The other routes reuse the same shell and text primitives (H1, lead paragraph, H2, body, code block with Copy) and port the existing content from `docs-data.ts` and the current `app/docs/page.tsx` sections. Add no new visuals.
- Drop the "CLI commands" sidebar item. There is no source content for it.

**Search ⌘K (sidebar pill).** Opens a small dialog that filters the docs routes plus `SDK_API_ITEMS` names client-side. It supports Esc, the arrow keys, and Enter to navigate. Keep it small.

**Overview.** Built from `DocsIntent`:
- The violet scene card with the `npx @notchthing/cli init my-widget` pill plus Copy (icon-only on the phone).
- "How a plugin works" in the index plus pane pattern, with the five items and their visuals from the board.
- "Using an agent?" with a `/llms-full.txt` link and a "copy the agent prompt" button that copies `AGENT_ONESHOT_PROMPT`.
- A "Next: Quickstart" link.

**SDK.** Built from `DocsIntentSDK`:
- The index lists **every** `SDK_API_ITEMS` entry, grouped by category, all categories included.
- Compute counts. "31 building blocks" must be `SDK_API_ITEMS.length` (or the real primitive count, derived). Remove the "Context, manifest and the other 10" link, because the list is now complete.
- The pane shows the signature, the description, a small preview where the board draws one (ring, badge, segmented, heatmap, text, button), and a Copy button that copies the signature.
- Remove "Full reference".
- The Filter field filters the index live.

**Versions.** Replace every hard-coded `v2.4.4` / "Host v2.4.4" with `LATEST_VERSION`:
- `docs/page.tsx` metadata and JSON-LD;
- `DocsAgentBar`;
- `docs-data.ts` badges.

**Redirects from the old one-page anchors.** On `/docs`, a tiny client effect maps the hash to the new route with `router.replace`:

| Old anchor | New route |
|---|---|
| `#quickstart` | `/docs/quickstart` |
| `#manifest` | `/docs/manifest` |
| `#primitives` | `/docs/sdk` |
| `#simulator-testing` | `/docs/testing` |
| `#permissions` | `/docs/permissions` |
| `#local-mcp` | `/docs/mcp` |
| `#publish` | `/docs/publish` |
| `#invariants` | `/docs` (stay) |

Add the new routes to `sitemap.ts` and to `buildLlmsTxt()` link lists. Change no other `llms`/`docs.md` content.

### Plugins (`PluginsIntent`, `PluginsIntentPasted`)

- The ember scene card holds the paste field plus Check. Keep the existing logic: `parseCommunitySource`, then `router.push(sharePath)`.
- The "Official" list uses the index plus pane pattern. The pane shows:
  - the name and an Install pill;
  - a mini notch (black, as drawn), the description;
  - the "It can" permission list, using the plain-English strings below.
- Install hrefs stay exactly `notchthing://install/<id>`.

**Paste results** (server-rendered from `searchParams`, so they stay shareable; shown under the scene card in the same pane style):

| Case | What shows | Link |
|---|---|---|
| Repo with a manifest | Name, source line, permissions; Repo and Install buttons | Existing deep link `notchthing://install?repo=…` |
| Repo without a manifest | Keep the shipped error string verbatim; "Install via NotchThing" | Same deep link |
| Registry feed | Feed host, "Add feed in NotchThing" (`notchthing://registry/add?url=…`), and plugin rows | Each row's Install is `notchthing://install?registry=…&id=…` |

- `.zip`: keep the current behaviour and deep link.
- Keep the registry fetch with `revalidate: 300` and its fallback list.

**Permission strings:**

| Permission | String |
|---|---|
| files | Open and Quick Look files you drop |
| notifications | Show banners inside the notch |
| mcp | Give your agents tools on 127.0.0.1 |
| processes | See when claude, codex or cursor run |
| clipboard | Read what you copy, when you ask |
| notes | Read and add Apple Notes |

Any other permission shows its raw name only.

"Make your own" links to `/docs`.

### Privacy (`PrivacyIntent`)

Copy it **verbatim**: it has been checked against the app source and corrects false claims on the live page.
- The tide scene card shows three struck-through pills: Screen Recording, Microphone, System Audio.
- "Where your data goes" uses the index plus pane pattern, in two groups:
  - **Stays on your Mac:** music library, Pocket, Notes, Plugin secrets.
  - **Goes online only for:** Music links, GitHub, Feeds and .zip links, Plugins you approve.
- Each item has its text and host exactly as in the board.
- "This website" is the Vercel Analytics line.

### Download, Changelog, 404

Port each board. Download keeps `release.ts` (DMG URL, fallback to `LATEST_VERSION`) and the brew command with Copy.

## Hard rules

- **R1. Scope.** Edit only `apps/web/**`.
  - Do not run git commands (no checkout, stash, reset, commit or push), deploy, or add dependencies.
  - The working tree has unrelated uncommitted macOS work: never touch it.
- **R2. File size.** Every file is 450 lines or fewer. No `any` escapes and no `as` casts beyond what exists today.
- **R3. Wired affordances.** Every visible affordance has a working handler or link. If you cannot wire one, remove it and say so in `NOTES.md`.
- **R4. Preserved routes.** Keep every existing route and output working:
  - `/download/latest`, `/llms.txt`, `/llms-full.txt`, `/docs.md`, `/schemas/*`, `robots`, `sitemap`, `opengraph-image`;
  - the `llms*` and `docs.md` bodies must stay byte-identical, except for the new docs route links in `llms.txt`.
- **R5. Real data.** No invented content. Copy comes from the boards or the existing source. Counts are computed.
- **R6. Accessibility.**
  - Real buttons and links.
  - Visible focus rings (`2px` ink outline, 2px offset).
  - `aria-label` on icon-only buttons.
  - Contrast at least 4.5:1 for text.
  - `prefers-reduced-motion` honoured.
- **R7. Build gate.** `cd apps/web && npx tsc --noEmit && npm run build` must pass.
  - The sandbox may lack network for `next/font` and the GitHub fetches. If the build fails only for network reasons, say so in `NOTES.md`; the orchestrator runs the build outside the sandbox.

## Deliverable per phase

At the end of each phase, append to `docs/web-redesign/NOTES.md`:
- the files changed;
- any decisions you made;
- anything removed under R3;
- anything not done.
