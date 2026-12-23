# NotchThing Styles

The one paid part of the app: nine ready-made styles and an editor. Everything else is free.

## How it fits together
- `Styles/StyleSpec.swift`: the one file format, used by ready-made styles, people's own styles and shared `.notchstyle` files.
- `Styles/NotchStyle.swift`: turns a spec into roles views draw with, and guarantees contrast. `.standard` is the original look.
- `Styles/StyleStore.swift`: chosen style (saved), preview (Settings only, never saved), active style (what the notch wears: chosen if licensed, else Standard).
- `Styles/StylesLicense.swift`, `PolarClient.swift`: key entry, launch check, removal.
- `Styles/StyleFile.swift`: import and export. Shared files are untrusted: size is capped, only editor fields survive, darkening and contrast are measured again, photos are re-encoded without location data.

## Where the ready-made styles live
In `private/styles/` (gitignored), because this repository is public. Copies must be backed up elsewhere. Don't put their colors in tests, docs or the simulator. Builds and tests pass without the folder.

## License of the styles
The app's code is AGPL-3.0, including everything in `Styles/`. The ready-made style files and their photos are not part of this repository and are not under the AGPL: they are sold separately and only ship inside official builds. Anyone may build the app without them, and may make and share styles of their own. This is the intent, not legal advice; have it checked before selling.

## Building
```bash
POLAR_ORGANIZATION_ID=… POLAR_BENEFIT_ID=… POLAR_CHECKOUT_URL=https://… VERSION=… ./scripts/release.sh
```
Without `POLAR_CHECKOUT_URL` the build has no paid styles and no mention of them. With it, the script stops if an ID or the styles are missing. `POLAR_SANDBOX=1` talks to Polar's test system. The IDs are public; there is no secret in the app.

In a debug build, `NT_STYLES_UNLOCKED=1` unlocks Styles.

## Checking a change
```bash
cd apps/macos
NT_RENDER_DIR=/tmp/out NT_STYLES_DIR=$PWD/../../private/styles NT_STYLE=porcelain,dusk swift test --filter renderStyles
NT_RENDER_DIR=/tmp/out NT_STYLES_DIR=$PWD/../../private/styles swift test --filter StylesSettingsRender
```
The first draws every plugin and state in the given styles, the second every Settings and license state.

## Before selling
1. Own the Dusk, Ember and Tide photos, or have a license to resell them.
2. Polar: product at $9 one time, license key benefit, limit 3 activations, no expiry. Refund policy 14 days.
3. Test with `POLAR_SANDBOX=1`: buy, unlock, a fourth Mac, remove, refund. Check that a refund revokes the key.
4. Release the app with the three values above.
5. Set `NEXT_PUBLIC_STYLES_CHECKOUT_URL` on the website. That turns on the styles section, FAQ, `/terms` and the privacy lines. Read `/terms` first.
6. Add Styles to the README and changelog.
