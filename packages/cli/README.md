# @notchthing/cli

Developer CLI for scaffolding, validating, hot-reloading, and live-previewing **NotchThing** macOS notch plugins (v2.1).

## Commands

```bash
# Scaffold a new SDK v2.1 plugin with unit tests
npx @notchthing/cli init my-plugin

# Validate manifest.json and plugin.js
npx @notchthing/cli validate ./my-plugin

# Hot-reload into NotchThing DevPlugins/ + launch live browser simulator (http://127.0.0.1:41925)
npx @notchthing/cli dev ./my-plugin --preview
```

Full documentation: https://notchthing.vercel.app/docs
