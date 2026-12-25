# App Store edition

One app, two editions, one codebase. **No feature is cut or reduced for the App Store.** When a rule blocks the way something is built, build it another way; if no way exists, the owner decides, not the build flag.

- Website edition: `scripts/release.sh`, unchanged (Developer ID, Sparkle).
- App Store edition: `NT_APPSTORE=1` sets the `APPSTORE` compile flag. `Edition.isAppStore` picks the route at run time.
- Try it: `scripts/appstore.sh test`. Its own ID, data and MCP port (`41921`), so the installed app is untouched, and a shop that charges nothing (`TESTSHOP`).
- Package it: `scripts/appstore.sh upload`. Xcode makes the certificates and profile for `TEAM_ID` (it must be signed in to that team). Refuses the test shop, and never uploads by itself.
- Both need the ready-made styles: `STYLES_DIR`, default `private/styles`.

## Rules

- `IF` code runs a system tool `THEN` check it in the sandbox first `BECAUSE` `ps` can't start there and `lsof` returns nothing.
- `IF` a path outlives a launch `THEN` hand it to `FileGrants` or save a bookmark `BECAUSE` macOS takes access back when the app quits.
- `IF` you need the person's home folder `THEN` use `URL.realHome` `BECAUSE` the usual calls return the app's container.
- `NEVER` read past the arguments in `NativeProcessTable`: the environment follows, and can hold secrets.
- `IF` something plays from the web `THEN` it goes through `attachWebViewToHostPanelIfNeeded` `BECAUSE` that is the one place that puts the player on screen. Closing the window pauses.
- YouTube is driven only through its documented player interface.
- `NEVER` mention Polar, license keys or buying anywhere else in this edition `BECAUSE` rule 3.1.1 allows only in-app purchase. `scripts/appstore.sh` searches the program for the words.
- `NEVER` write a price in code: show what the App Store returns.
- `IF` code runs a plugin that didn't ship with the app `THEN` ask `PluginRuntimeCoordinator.mayRun` or `Edition.allowsCommunityPlugins` first `BECAUSE` rule 4.7.2 needs Apple's permission.
- `NEVER` build this edition in place: it has no Sparkle, so it would rewrite `Package.resolved`.

## Where each feature stands

| Feature | Route in this edition | Status |
|---|---|---|
| Songs, Pocket files after a restart | Bookmarks, `FileGrants` | Works: checked in a sandboxed helper built from the same files |
| Running agents, folder, CPU | `NativeProcessTable` | Works |
| Claude, Codex and other tools' plan, limits, activity | Person shares the files once, in the plugin's options | Access survives a restart and a replaced file. Not tried with the real panel |
| Live Claude limits | Script kept in `~/.claude/notchthing`, run through `sh` | Tested in a temporary home. Review risk (2.4.5) |
| Shortcuts (⌥N, ⌥Space, ⇧⌘K, plugins) | `SystemHotKeys`, no permission needed | They register. Real key presses not tried. macOS 15.0-15.1 may refuse ⌥-only ones; watching the keyboard is the fallback |
| MCP | Same | Works |
| Fan and temperature | IOKit exception | Opens in the sandbox. Apple must approve |
| Music | Music's own scripting access | Not tried |
| Spotify, Notes | Apple Events exception | Not tried. Apple must approve |
| Paste for you (Enter) | Post-event permission | Not tried. Other apps report rejections |
| YouTube | YouTube's own player in a small window that stays on screen | Works: a real song played, paused, closed, came back, seeked and moved on. Videos whose owner blocks other sites show “Open in browser” |
| SoundCloud | The same window | Works: a real song played, paused in the player, came back |
| Spotify links without the Spotify app | The same window | Built. Not tried with a real song |
| Styles | In-app purchase: one at a time, or all (`StylesPurchases`) | Tested against a stand-in. The ten products exist in App Store Connect. Real purchases not tried |
| Community plugins, plugin development | Off until Apple agrees: one switch, `Edition.allowsCommunityPlugins` | The six built-in ones work |
| Library from the website edition | Person picks the folder; copied, applied at the next launch, old data kept (`LibraryImport`) | Tested with made-up data |
| Updates | App Store | Works |

## Styles in the App Store

| Product ID (non-consumable) | Unlocks |
|---|---|
| `com.notchthing.app.styles.all` | Every style, new ones, and the person's own |
| `com.notchthing.app.styles.<style id, - written as _>` | That one style |

IDs can't be changed or reused once made. Website licenses and App Store purchases are separate: neither unlocks the other edition.

## Submission log

Newest first. Add a line for every upload, submission, answer from Apple and release. Never write contact details, account details or review worries here: this repo is public.

| Date | What happened |
|---|---|
| 2026-12-26 | 2.6.0 (build 2.6.0) uploaded and submitted for review with all ten styles. Status then: Waiting for Review. Release is manual, so approval alone doesn't put it live |
| 2026-12-25 | Listing, ten products, price (free), age rating and screenshots filled in. 174 countries: mainland China needs a security assessment first |

What the listing declares, to keep true when the app changes:

- **Privacy:** product interaction, device ID, coarse location and advertising data (linked, tracking), and performance data (linked). All of it is for the YouTube, SoundCloud and Spotify players: the app itself collects nothing. "Data Not Collected" doesn't fit, because Apple counts what embedded web players collect.
- **Content rights:** shows third-party content, with the necessary rights.
- **Age rating:** 9+, with advertising (YouTube's player) and health topics (habit suggestions).

## Next

1. **Approved:** the owner says when to release. Press release on the version page, then log it here.
2. **Rejected:** read Apple's message on the App Review page, fix it by building the feature another way (never by cutting it), upload a new build number, reply and resubmit.
3. Still not tried: a real purchase, refund and restore with a sandbox Apple Account, and the features above marked “Not tried”, on the store build.
4. Apple's answer on community plugins, then `Edition.allowsCommunityPlugins`.

## Sending a new build

1. `VERSION=2.6.0 BUILD_NUMBER=2.6.1 scripts/appstore.sh upload`. `VERSION` must match the version page (left out, it is the website's `LATEST_VERSION`). `BUILD_NUMBER` has at most three parts, and Apple never takes the same one twice: 2.6.0 is used.
2. Send it, from the repo root. This uploads for real, so only with the owner's go-ahead:

   ```sh
   W=dist/appstore-build/upload
   cp $W/export.plist $W/send.plist
   plutil -replace destination -string upload $W/send.plist
   xcodebuild -exportArchive -archivePath $W/NotchThing.xcarchive -exportPath $W/sent \
     -exportOptionsPlist $W/send.plist -allowProvisioningUpdates
   ```

   The warning about a missing dSYM is harmless: it only means crash reports have no function names. Processing took about five minutes.
3. On the version page pick the build, save, then **Add for Review** and choose the draft submission. New products are added to the same draft from their own pages.
