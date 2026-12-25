# App Store edition

One app, two editions, one codebase. **No feature is cut or reduced for the App Store.** When a rule blocks the way something is built, build it another way; if no way exists, the owner decides, not the build flag.

- Website edition: `scripts/release.sh`, unchanged (Developer ID, Sparkle).
- App Store edition: `NT_APPSTORE=1` sets the `APPSTORE` compile flag. `Edition.isAppStore` picks the route at run time.
- Try it: `scripts/appstore-test.sh`. Its own ID, data and MCP port (`41921`), so the installed app is untouched.

## Rules

- `IF` code runs a system tool `THEN` check it in the sandbox first `BECAUSE` `ps` can't start there and `lsof` returns nothing.
- `IF` a path outlives a launch `THEN` hand it to `FileGrants` or save a bookmark `BECAUSE` macOS takes access back when the app quits.
- `IF` you need the person's home folder `THEN` use `URL.realHome` `BECAUSE` the usual calls return the app's container.
- `NEVER` read past the arguments in `NativeProcessTable`: the environment follows, and can hold secrets.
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
| Updates | App Store | Works |

## Before submitting

1. Community plugins: rule 4.7.2 needs Apple's permission to give JavaScript plug-ins native features.
2. YouTube and Spotify terms: background playback, and selling anything next to Spotify playback.
3. Styles: in-app purchase in place of Polar.
4. Moving an existing library into the container. Test on a copy: a container migration moves files, it doesn't copy them.
5. App Store certificates, provisioning, privacy manifest, listing.
