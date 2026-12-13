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
  "notes",
  "mcp",
  "processes",
  "telemetry",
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
    minHostVersion: "2.3.0",
    author: os.userInfo().username || "developer",
    repository: `https://github.com/yourname/notchthing-${slug}`,
    description: `${name} plugin for NotchThing.`,
    entry: "plugin.js",
    permissions: ["notifications"],
    preferences: [
      { key: "goal", title: "Daily Goal", type: "number", defaultValue: 10 },
    ],
  };

  const pluginJS = `definePlugin({
  initialState: { count: 0 },

  onMount(ctx) {
    const saved = ctx.storage.get("count");
    if (typeof saved === "number") ctx.setState({ count: saved });
  },

  renderCollapsed(state) {
    if (state.count === 0) return null;
    return {
      left: ui.icon("sparkles", { color: "green", size: 12 }),
      right: ui.text(String(state.count), { size: "xs", mono: true, color: "green" }),
      priority: 40,
    };
  },

  renderCard(state, ctx) {
    const goal = Math.max(1, Number(ctx.preferences.goal) || 10);
    return ui.vstack({ align: "center", spacing: 8 }, [
      ui.ring(Math.min(1, state.count / goal), {
        color: "green",
        size: 62,
        label: String(state.count),
      }),
      ui.orb({ icon: "plus", variant: "neutral", actionId: "inc" }),
    ]);
  },

  renderExpanded(state, ctx) {
    const goal = Math.max(1, Number(ctx.preferences.goal) || 10);
    return ui.hstack({ align: "center", spacing: 14 }, [
      ui.vstack({ align: "leading", spacing: 2 }, [
        ui.text("${name}", { size: "xs", color: "muted" }),
        ui.text(state.count + " / " + goal, { size: "hero", mono: true, color: "green" }),
      ]),
      ui.spacer(),
      ui.orb({ icon: "arrow.counterclockwise", variant: "neutral", actionId: "reset" }),
      ui.orb({ icon: "plus", variant: "amber_solid", actionId: "inc" }),
    ]);
  },

  onAction(actionId, _payload, ctx) {
    if (actionId === "inc") {
      const next = ctx.state.count + 1;
      ctx.setState({ count: next });
      ctx.storage.set("count", next);
    } else if (actionId === "reset") {
      ctx.setState({ count: 0 });
      ctx.storage.set("count", 0);
    }
  },
});
`;

  const testJS = `import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import vm from "node:vm";
import { ui } from "@notchthing/sdk";
import { createTestPlugin } from "@notchthing/sdk/testing";

function loadPlugin() {
  let def;
  const code = fs.readFileSync(new URL("../plugin.js", import.meta.url), "utf8");
  vm.runInNewContext(code, { definePlugin: (d) => { def = d; }, ui, console });
  return def;
}

test("${name} increments and resets count", () => {
  const harness = createTestPlugin(loadPlugin(), { preferences: { goal: 5 } });
  assert.equal(harness.renderCollapsed(), null);
  harness.action("inc");
  assert.equal(harness.state.count, 1);
  assert.ok(harness.renderCard());
  harness.action("reset");
  assert.equal(harness.state.count, 0);
});
`;

  fs.mkdirSync(path.join(dir, "test"), { recursive: true });
  fs.writeFileSync(path.join(dir, "manifest.json"), JSON.stringify(manifest, null, 2) + "\n");
  fs.writeFileSync(path.join(dir, "plugin.js"), pluginJS);
  fs.writeFileSync(path.join(dir, "test", "plugin.test.mjs"), testJS);
  console.log(`Created NotchThing SDK v2.1 plugin in ${dir}`);
  console.log(`Next: notchthing validate ${slug} && notchthing dev ${slug} --preview`);
}

function cmdValidate(dirArg) {
  const dir = path.resolve(process.cwd(), dirArg || ".");
  const manifestPath = path.join(dir, "manifest.json");
  if (!fs.existsSync(manifestPath)) {
    console.error(`FAIL: manifest.json not found in ${dir}`);
    process.exit(1);
  }
  const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
  const required = ["id", "name", "shortName", "icon", "version", "minHostVersion", "author", "repository", "description", "entry", "permissions"];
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
