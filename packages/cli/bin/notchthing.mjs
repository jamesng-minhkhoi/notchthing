#!/usr/bin/env node
import fs from "node:fs";
import path from "node:path";
import os from "node:os";
import { startSimulatorServer } from "./simulator.mjs";

const args = process.argv.slice(2);
const command = args[0];
const hasPreviewFlag = args.includes("--preview");
const targetArg = args.slice(1).find((a) => !a.startsWith("--"));

const VALID_PERMISSIONS = new Set([
  "network",
  "notifications",
  "files",
  "clipboard",
  "calendar",
  "mcp",
  "processes",
]);

function usage() {
  console.log(`
NotchThing Plugin CLI (v2.1.0)

Usage:
  notchthing init <plugin-name>        Scaffold a new NotchThing plugin
  notchthing validate [dir]            Validate manifest.json and plugin.js
  notchthing dev [dir] [--preview]     Hot-reload in DevPlugins/ (+ browser simulator with --preview)
`);
}

function cmdInit(name) {
  if (!name) {
    console.error("Error: Please provide a plugin name (e.g. notchthing init my-widget)");
    process.exit(1);
  }
  const slug = name.toLowerCase().replace(/[^a-z0-9-]/g, "-");
  const dir = path.resolve(process.cwd(), slug);
  fs.mkdirSync(dir, { recursive: true });

  const manifest = {
    id: `com.community.${slug}`,
    name: name,
    shortName: name.slice(0, 10),
    icon: "sparkles",
    version: "1.0.0",
    minHostVersion: "2.0.0",
    author: os.userInfo().username || "developer",
    repository: `https://github.com/yourname/notchthing-${slug}`,
    description: `${name} plugin for NotchThing.`,
    entry: "plugin.js",
    permissions: ["notifications"],
    preferences: [
      { key: "greeting", title: "Greeting", type: "text", defaultValue: "Hello from NotchThing" },
    ],
  };

  const pluginJS = `definePlugin({
  initialState: { count: 0 },

  onMount(ctx) {
    const saved = ctx.storage.get("count");
    if (typeof saved === "number") ctx.setState({ count: saved });
    console.log("${name} mounted");
  },

  renderCollapsed(state) {
    if (state.count === 0) return null;
    return {
      left: ui.icon("sparkles", { color: "green", size: 12 }),
      right: ui.text(String(state.count), { size: "xs", mono: true, color: "green" }),
      priority: 40,
    };
  },

  renderExpanded(state) {
    return ui.hstack({ align: "center", spacing: 12 }, [
      ui.vstack({ align: "leading", spacing: 2 }, [
        ui.text("${name}", { size: "xs", color: "muted" }),
        ui.text("Count: " + state.count, { size: "lg", mono: true }),
      ]),
      ui.spacer(),
      ui.button({ label: "+1", style: "primary", actionId: "inc" }),
    ]);
  },

  onAction(actionId, _payload, ctx) {
    if (actionId === "inc") {
      const next = ctx.state.count + 1;
      ctx.setState({ count: next });
      ctx.storage.set("count", next);
    }
  },
});
`;

  fs.writeFileSync(path.join(dir, "manifest.json"), JSON.stringify(manifest, null, 2) + "\n");
  fs.writeFileSync(path.join(dir, "plugin.js"), pluginJS);
  console.log(`Created NotchThing plugin in ${dir}`);
  console.log(`Next: notchthing validate ${slug} && notchthing dev ${slug}`);
}

function cmdValidate(dirArg) {
  const dir = path.resolve(process.cwd(), dirArg || ".");
  const manifestPath = path.join(dir, "manifest.json");
  if (!fs.existsSync(manifestPath)) {
    console.error(`FAIL: manifest.json not found in ${dir}`);
    process.exit(1);
  }
  const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
  const required = ["id", "name", "shortName", "icon", "version", "minHostVersion", "author", "description", "entry", "permissions"];
  for (const key of required) {
    if (!(key in manifest)) {
      console.error(`FAIL: manifest.json missing required field "${key}"`);
      process.exit(1);
    }
  }
  for (const p of manifest.permissions) {
    if (!VALID_PERMISSIONS.has(p)) {
      console.error(`FAIL: unknown permission "${p}"`);
      process.exit(1);
    }
  }
  const entryPath = path.join(dir, manifest.entry);
  if (!fs.existsSync(entryPath)) {
    console.error(`FAIL: entry file "${manifest.entry}" not found`);
    process.exit(1);
  }
  const source = fs.readFileSync(entryPath, "utf8");
  if (!source.includes("definePlugin(")) {
    console.error(`FAIL: ${manifest.entry} must call definePlugin(...)`);
    process.exit(1);
  }
  console.log(`PASS: ${manifest.id}@${manifest.version} is valid.`);
  return manifest;
}

function cmdDev(dirArg) {
  const dir = path.resolve(process.cwd(), dirArg || ".");
  const manifest = cmdValidate(dir);
  const devRoot = path.join(os.homedir(), "Library", "Application Support", "NotchThing", "DevPlugins", manifest.id);
  fs.mkdirSync(devRoot, { recursive: true });

  const sync = () => {
    fs.copyFileSync(path.join(dir, "manifest.json"), path.join(devRoot, "manifest.json"));
    fs.copyFileSync(path.join(dir, manifest.entry), path.join(devRoot, manifest.entry));
    console.log(`[${new Date().toLocaleTimeString()}] Hot-reloaded ${manifest.id} → DevPlugins/`);
  };

  const sim = hasPreviewFlag ? startSimulatorServer(dir, manifest) : null;

  sync();
  console.log(`Watching ${dir} for changes (Ctrl+C to stop)...`);
  fs.watch(dir, (_event, filename) => {
    if (filename === "manifest.json" || filename === manifest.entry) {
      try {
        sync();
        if (sim) sim.reload();
      } catch (err) {
        console.error("Sync error:", err.message);
      }
    }
  });
}

if (command === "init") cmdInit(targetArg);
else if (command === "validate") cmdValidate(targetArg);
else if (command === "dev") cmdDev(targetArg);
else usage();
