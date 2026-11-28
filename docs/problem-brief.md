# Problem Brief: Streaming Link Playback & Notch Music Stash

- **Decision:** Choose the v1 playback and ingestion architecture for YouTube, Spotify, and SoundCloud links alongside local audio files in a dedicated macOS notch music stash & player.
- **Owner:** Founder / Solo Builder · **Constraint:** Direct-download indie macOS app (outside Mac App Store), freemium ($0 base / $12–$19 lifetime Pro), solo-developer maintenance budget.
- **Best current guess:** A hybrid engine — native `AVPlayer`/`AVAudioEngine` for local files, embedded `WKWebView` (or resolved stream) for YouTube & SoundCloud, and metadata + Spotify app/Web Playback SDK handoff for Spotify — minimizes legal/DRM risk while delivering a seamless "drop and play" notch experience (`unverified`).

---

## Competitive Landscape & Positioning

| Reference | Model | What they do well | Gap this product owns |
|---|---|---|---|
| **Notchy** (`attributed`, user research, 2026-11-29) | Paid ($24.99 lifetime) | Music controls, artwork, lyrics, audio switching, floating player, 78 features | System Now Playing controller only; no drag-drop multi-source music stash/library |
| **NotchNook** (`attributed`, user research, 2026-11-29) | Paid | Music controls, calendar, widgets, file shelf, notch interaction | Generalist notch suite; lacks dedicated music organization (folders/tags/search) |
| **Magnetite** (`attributed`, user research, 2026-11-29) | Free / OSS | Dedicated music focus, ferrofluid visualizer, 2-finger swipe, bottom-edge scrub | External player controller; cannot stash/organize YouTube, SoundCloud, or local tracks |
| **DynamicIsland** (`attributed`, user research, 2026-11-29) | Free / OSS | Spotify/Apple Music/browser playback, hover-to-expand, visualizer | Mirrors active app only; no persistent library or drag-drop capture |
| **Cove** (`attributed`, user research, 2026-11-29) | Free + $5 Pro | Music controls, timers, live activities, AirPods info, file shelf | Broad utility shelf rather than a deep music stash & player |
| **TopNotch** (`attributed`, user research, 2026-11-29) | Free / OSS | Now Playing, file drop shelf, quick notes, Pomodoro | Productivity grab-bag; not a dedicated music library or multi-source player |

**Positioning thesis:** Zero non-music utility bloat (no calendar, notes, Pomodoro, or generic file shelf). Combine **Magnetite's** tactile notch-native music craft (visualizer, 2-finger swipe, bottom-edge scrub) with a **persistent, drag-and-drop multi-source music stash** (YouTube, Spotify, SoundCloud, local files) organized by folders, tags, and instant search.

---

## Jobs

- **Capture in the moment:** When I'm browsing YouTube, Spotify, SoundCloud, or Finder and find a track/mix/video I want to hear later, I want to drag-and-drop it straight onto the MacBook notch (or use a quick-paste hotkey) so I don't lose it in 40 browser tabs or a messy Downloads folder — claim: `unverified` (founder hypothesis, 2026-11-29).
- **Organize without friction:** When I've collected dozens of links and local audio files across work, chill, and DJ/reference moods, I want folders, tags, and fast search right from the notch so I can pull up the exact vibe without opening a heavy music app — claim: `unverified` (founder hypothesis, 2026-11-29).
- **Play anywhere on my Mac:** When I switch between my built-in notched MacBook display and an external monitor, I want the player to stay accessible at the top center of the active screen (or detach into a floating mini-player) so my controls and drop target never disappear — claim: `inferred` (standard multi-display macOS notch-utility expectation; verify with multi-monitor user testing).

---

## Evidence

| Claim | Status | Evidence | Maturity |
|---|---|---|---|
| Users lose track of music/mixes across YouTube, SoundCloud, Spotify tabs and local files | `unverified` | Founder observation (2026-11-29) | `anecdote` |
| Existing notch apps focus on system Now Playing control or generalist widgets rather than multi-source music stashing | `attributed` | User-compiled competitor review of 6 notch apps (2026-11-29) | `repeated` |
| Direct-download macOS notch utilities (outside MAS) can use Accessibility/window-level APIs and bundled/external helpers without App Store sandboxing blocks | `inferred` | macOS platform architecture; requires prototype verification | `candidate` |
| Spotify does not allow unauthenticated full-track audio extraction; full playback requires Spotify Premium + Web Playback SDK or handoff to the Spotify desktop app | `inferred` | Spotify Developer Platform terms & SDK constraints; verify current SDK behavior before build | `candidate` |
| YouTube & SoundCloud stream URLs frequently break or rate-limit when scraped via `yt-dlp` without ongoing updates | `inferred` | Known ecosystem maintenance pattern for `yt-dlp` wrappers; verify with 2-week soak test | `candidate` |

---

## Options (How Streaming Links Play in v1)

### 1. Do nothing (Local files + Bookmark launcher only)
- **How it works:** Play local audio files natively; for YouTube/Spotify/SoundCloud links, store metadata + thumbnail and open the URL in the user's default browser/app on play.
- **Cost of carry / trade-off:** Zero streaming maintenance and zero DRM/ToS risk, **but** breaks the core "music player" promise — clicking play kicks the user out to Chrome/Spotify instead of playing from the notch.

### 2. Stream / Audio Extraction (`yt-dlp` + Spotify metadata/handoff)
- **How it works:** Bundle or invoke `yt-dlp` for YouTube and SoundCloud audio streams played through native `AVPlayer`; for Spotify, fetch oEmbed/API metadata and hand off playback to the Spotify desktop app.
- **Pros:** Native audio controls (EQ, gapless, AirPlay, Now Playing Center, low RAM), works well with ferrofluid/waveform visualizer data.
- **Cons:** High maintenance burden (YouTube/SoundCloud break extractors frequently), potential ToS/DMCA exposure if distributed as a commercial binary with `yt-dlp` bundled, and Spotify still cannot be extracted cleanly.

### 3. Embedded WebViews for all streaming links + Native for local files
- **How it works:** Local files play via `AVPlayer`/`AVAudioEngine`. YouTube and SoundCloud play via hidden/mini `WKWebView` embeds controlled via JS bridge (with optional toggleable mini-video popover for YouTube). Spotify plays 30s previews via embed or full tracks via Spotify Web Playback SDK / Spotify desktop app bridge.
- **Pros:** Uses official player surfaces (lower ToS risk than scraping), handles YouTube/SoundCloud reliably without extractor breakage, and naturally supports the toggleable YouTube mini-video popover.
- **Cons:** Higher RAM/CPU per active `WKWebView`; YouTube ads/cookie/sign-in edge cases; audio visualizer for WebView sources requires WebAudio/system tap or simulated fallback if cross-origin blocks analyser nodes.

### 4. Candidate (Recommended): Hybrid Native + Official Embed/Bridge
- **How it works:**
  1. **Local files** (`mp3`, `m4a`, `wav`, `flac`, `aac`, `aiff`): Native `AVPlayer`/`AVAudioEngine` with real-time FFT/waveform data, playback speed (0.5x–2.0x), audio output routing, `MPNowPlayingInfoCenter`, and media key support.
  2. **YouTube & SoundCloud**: Hidden `WKWebView` official embed/player bridge for v1 (no `yt-dlp` bundling in commercial binary), audio-only by default with an optional toggleable mini-video popover for YouTube, behind a clean `PlaybackAdapter` protocol.
  3. **Spotify**: Fetch track/playlist/album metadata via oEmbed/Web API, and control playback via **Spotify Desktop App bridge** (AppleScript / `spotify:` URI) when Spotify is installed, falling back to official Web Embed preview if not.
  4. **System Now Playing Fallback**: When the user's stash is idle, optionally mirror system-wide Now Playing (`MRMediaRemote` / Apple Music / Spotify / browser) so the notch stays useful at all times.
- **Pros:** Ship-safe for a commercial direct-download app, low ongoing breakage, works out of the box without forcing users to install CLI tools or configure API keys.
- **Cons:** Spotify full-track playback requires the Spotify desktop app; `WKWebView` uses more memory than pure audio streams; real-time audio visualizer on `WKWebView`/Spotify requires CoreAudio tap (`AudioHardwareCreateProcessTap` on macOS 14.2+) or fallback animation.

---

## Recommendation

- **Option 4 (Hybrid Native + Official Embed/Bridge)** — best balance of commercial ship-safety, zero-config UX, and architectural flexibility via a `PlaybackAdapter` interface.
- **Falsifier:** During a 1-week technical spike, if `WKWebView` YouTube/SoundCloud embeds fail background audio playback when the notch is collapsed, trigger excessive ad/login walls, or exceed >250 MB idle RAM, revisit Option 2 (user-managed `yt-dlp` helper).
- **Pilot:** Build a minimal macOS spike that accepts a dropped `.mp3`, YouTube URL, SoundCloud URL, and Spotify URL, resolves title/artwork, and plays/pauses each from a collapsed notch window. Measure playback success rate across 20 real-world URLs per source.
