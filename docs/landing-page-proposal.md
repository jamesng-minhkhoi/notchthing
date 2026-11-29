# Landing Page Proposal

**Status:** Direction proposal; not a build spec. **Research checked:** 2026-11-29. **Design canvas:** unavailable in this session; the directions below are written for review instead.

## Design read

For Mac listeners who collect music across browser tabs and local files, the page should show how one saved track moves from discovery into a personal stash and back to playback. Success means a visitor quickly understands capture, organization, playback, and the supported-source limits. Preserve the Magnetite Obsidian product language; do not turn the page into a generic SaaS marketing site.

## Reference research

| Product and observed page | Useful landing-page lesson | Keep out of our page |
|---|---|---|
| [Magnetite](https://magnetite.app/) | Leads with a plain, category-specific promise, then demonstrates the notch interaction as a short numbered sequence. Explains supported players and setup requirements near the download path. | It controls Spotify and Apple Music; our core promise is a persistent stash across sources. Do not imply equivalent service coverage or copy its liquid visual identity. |
| [Notchy](https://notchy.dev/) | Makes the product visible immediately with an interactive tour, then groups capabilities by use case and gives trial/pricing context. | The page emphasizes a very broad feature set and quantified claims. Our product should stay focused and publish only substantiated claims. |
| [NotchNook](https://getnotchnook.com/) | Shows a live-style product preview near the top and surfaces download, trial, and pricing early. The preview makes the notch interaction concrete. | Its broad widget catalog and large feature count would obscure our music-stash differentiator. Do not use its pricing or review claims. |
| [SuperIsland](https://dynamicisland.app/) | A concise feature list and a clear download path make the page easy to scan; it explicitly describes Now Playing as a remote for existing media apps. | It does not present a persistent multi-source music library, so avoid framing our app as just another Now Playing controller. |
| [Cove for Mac](https://heycove.app/) | Names system requirements and account/pricing terms near the hero, then demonstrates the music activity before its wider toolbox. | It has expanded into a broad utility suite; do not inherit that feature breadth. |
| [TopNotch](https://topnotch.app/) | Its current page is a useful example of a very direct single-purpose message. | This is a notch-hiding utility, not the music/file-shelf product described in the current brief. It is not a direct feature competitor. |

### Reference identity checks

- The current `DynamicIsland` entry appears to refer to **SuperIsland** at `dynamicisland.app`; use that name in the competitor notes if this is the intended project.
- **Cove** is ambiguous: `heycove.app` is a notch utility, while `covemac.app` currently describes a separate Mac workspace restoration product. The brief's feature description matches the former more closely.
- **TopNotch** at `topnotch.app` currently hides the notch. The described file shelf and productivity features do not match that site's current product.
- The current competitor descriptions in `problem-brief.md` are marked as attributed user research, not independently verified. Confirm the intended apps before using side-by-side comparisons or comparative claims publicly.

## What the references suggest

The strongest shared convention is a direct hero promise followed by an actual product demonstration and a low-friction next action. The pages diverge on breadth: Notchy, NotchNook, and Cove sell multi-tool suites, while Magnetite and SuperIsland center system playback. Our clearest position is the step they do not foreground: **capture a track or file, keep it in a library, and play it later from the notch.**

Use product evidence close to each claim. The app is still a working product, so any visual made from the wireframes must be labeled as a concept until replaced by a real capture. Do not add customer quotes, ratings, usage counts, performance numbers, or unsupported compatibility claims.

## Page directions

All directions use the existing monochrome design system. They differ in the story and first visual, not in palette or effects.

### A. The notch as a music home

Open with a large, authentic notch-player visual and a compact statement: **“Your music, right where you look.”** Follow with the stash workflow, supported sources, and the library view. This is the most immediately legible visual direction, but risks looking like a conventional Now Playing remote before the library story arrives.

### B. From found to playing — recommended

Open with a three-state product demonstration: a link or audio file being captured, the item appearing in Inbox/library, and the saved track playing in the notch. Headline: **“Save the music you find. Play it from your notch.”** Supporting line: **“Drop tracks from YouTube, Spotify, SoundCloud, or Finder into one Mac music stash. Organize them, then bring them back from the notch.”**

This makes the product's specific capture-and-return loop the proof and separates it from apps that only mirror another player's current track. Use actual UI captures when available; until then, label the sequence **Concept visualization**.

### C. The player as the hero

Lead with the expanded player and tactile playback controls, then introduce the library as the way to keep the next track ready. Headline: **“A player for the music you keep.”** This direction best shows the crafted playback surface, but its first impression overlaps more with Magnetite and SuperIsland.

**Recommendation:** B. It leads with the distinct product job and can still show the notch player as the outcome of the workflow.

## Recommended page outline

1. **Header:** Product wordmark; anchor links `How it works`, `Sources`, `FAQ`; one primary action. Keep the header quiet and avoid adding decorative badges.
2. **Hero:** Headline and concise explanation beside the three-state capture-to-play visual. A secondary text link scrolls to `How it works`.
3. **How it works:** Three ordered steps: `Drop it in` → `Keep it organized` → `Play it from the notch`. Use one real app image per meaningful step, not a repeated three-card template.
4. **Your library, still yours:** Show Spotlight search, Inbox, folders, and tags as one library view. Explain that the notch HUD stays player-first while library browsing opens separately.
5. **Works with your setup:** Name YouTube, Spotify, SoundCloud, and local audio. Show the notch and non-notched/external-display pill behavior. State that service playback depends on each provider's availability and app/embed behavior.
6. **Free and Pro:** Explain the documented Free limit and what Pro adds. Keep the Pro price marked `To be confirmed` internally; do not publish the PRD's unselected `$12–$19` range as a final price.
7. **FAQ:** Answer supported sources, Spotify desktop-app/fallback behavior, local files, non-notched Macs, the Free limit, and what happens when a provider blocks playback. Link to a real privacy policy and support contact once those destinations exist.
8. **Final action and footer:** Repeat the same primary action and disclose the current macOS requirement only after the release target is settled.

### CTA contract

- Until a public build and download destination exist, use `See how it works` as the primary action and scroll to the workflow. Do not present a nonfunctional download button.
- When a real beta signup destination exists, `Join the beta` can replace it and must open that form or page.
- When a signed public build is available, use `Download for Mac` and link to the verified installer. Keep one consistent primary action per release state.

## Strict design-system mapping

- **Color:** `#050507` as the page canvas; `#0D0E12` only for supporting surfaces; `#EDEDEF`, `#8E8E93`, and `#52525B` for the existing text roles. Use `border.rim` and `border.divider` sparingly. No additional marketing accent colors or gradients.
- **Artwork:** Only real album art may introduce color, using the documented `tint.artworkAmbient` at 12%. Do not add abstract glow, colored source badges, or decorative blobs.
- **Type:** Keep the SF Pro family and the established weights. The existing scale defines compact product UI only; it does not define a landing-page display/headline size or line-height. A web headline role must be added to `design-system.md` and approved before implementation if strict token-only sizing is required. Do not silently invent one in the build.
- **Spacing and shape:** Keep spacing on the documented 4pt grid and reuse documented radii by role. Do not create new card radii or pill styles for marketing decoration.
- **Product media:** Prefer real, labeled screenshots or a real recording. No fabricated UI, fake storefront badges, fabricated testimonials, ratings, or metrics. Until a real capture exists, mark visuals as a concept.

## Motion contract

- Default page experience is static: no autoplay hero, parallax, scroll-triggered reveals, ambient loops, or animated gradients.
- Use `motion.primitive` only for CTA press/hover and focus states, matching the documented `0.97×` press scale and focus halo. Keep focus visible without motion.
- If an actual product recording is used, make playback user-initiated and provide a static poster. Never make essential content depend on the recording.
- Honor reduced motion: replace any permitted movement with the system's `150ms easeOut` opacity crossfade. The page remains fully understandable without animation.

## Open decisions before implementation

- Confirm the intended products behind the `DynamicIsland`, `Cove`, and `TopNotch` competitor entries.
- Lock the product name, public CTA destination, launch macOS requirement, Free/Pro boundary, and Pro price.
- Define a landing-page headline type token (size, line height, and responsive behavior) if the page must remain strictly token-based.
- Capture the actual app at desktop and mobile widths before presenting the UI as shipped product evidence.

## Sources

Official pages reviewed on 2026-11-29: [Magnetite](https://magnetite.app/), [Notchy](https://notchy.dev/), [NotchNook](https://getnotchnook.com/), [SuperIsland](https://dynamicisland.app/), [Cove](https://heycove.app/), and [TopNotch](https://topnotch.app/).

Local product contracts: [design-system.md](design-system.md), [motion-system.md](motion-system.md), [problem-brief.md](problem-brief.md), [prd.md](prd.md), and [wireframes.md](wireframes.md).
