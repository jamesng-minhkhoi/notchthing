# @notchthing/sdk

TypeScript SDK for building declarative, sandboxed macOS notch plugins for **NotchThing** (SDK v2.1, Host v2.3+).

## Quick Start

```bash
npm install @notchthing/sdk
```

```ts
import { definePlugin, ui } from "@notchthing/sdk";

export default definePlugin({
  initialState: { count: 0 },

  renderCollapsed: (s) =>
    s.count > 0 ? { right: ui.text(`Count: ${s.count}`, { mono: true }) } : null,

  // Compact 172pt card shown inside the 4-column Overview tray
  renderCard: (s) =>
    ui.vstack({ align: "center", spacing: 8 }, [
      ui.ring(Math.min(1, s.count / 10), { color: "green", size: 62, label: String(s.count) }),
      ui.orb("plus", "inc", { style: "orb" }),
    ]),

  // Dedicated full view
  renderExpanded: (s) =>
    ui.hstack({ align: "center", spacing: 12 }, [
      ui.text(String(s.count), { size: "hero", mono: true, color: "green" }),
      ui.spacer(),
      ui.orb("plus", "inc", { style: "orb_amber_solid" }),
    ]),

  onAction(id, _payload, ctx) {
    if (id === "inc") ctx.setState({ count: ctx.state.count + 1 });
  },
});
```

## Zero-macOS Unit Testing (`@notchthing/sdk/testing`)

```js
import assert from "node:assert/strict";
import { createTestPlugin } from "@notchthing/sdk/testing";
import myPlugin from "./plugin.js";

const harness = createTestPlugin(myPlugin, { preferences: { goal: 5 } });
harness.triggerAction("inc");
assert.equal(harness.state.count, 1);
assert.ok(harness.renderCard());
```

Full documentation: https://notchthing.vercel.app/docs
