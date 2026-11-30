# @notchthing/sdk

TypeScript SDK for building declarative, sandboxed macOS notch plugins for **NotchThing** (SDK v2.0).

## Quick Start

```bash
npm install @notchthing/sdk
```

```ts
import { definePlugin, ui } from "@notchthing/sdk";

export default definePlugin({
  initialState: { count: 0 },
  renderCollapsed: (s) => ({ right: ui.text(`Count: ${s.count}`, { mono: true }) }),
  renderExpanded: (s) =>
    ui.hstack({ spacing: 10 }, [
      ui.text(`Count: ${s.count}`, { size: "lg", mono: true }),
      ui.button({ label: "+1", style: "primary", actionId: "inc" }),
    ]),
  onAction(id, _payload, ctx) {
    if (id === "inc") ctx.setState({ count: ctx.state.count + 1 });
  },
});
```

Full documentation: https://notchthing.vercel.app/docs
