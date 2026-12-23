import test from "node:test";
import assert from "node:assert/strict";
import { definePlugin, ui } from "../dist/index.js";
import { createTestPlugin } from "../dist/testing.js";

test("SDK v2.1 primitives emit valid NotchNode contracts", () => {
  const ruler = ui.ruler(0.65, { ticks: 41, color: "amber" });
  assert.equal(ruler.type, "ruler");
  assert.equal(ruler.ticks, 41);

  const brand = ui.brand("claude", { tiled: true });
  assert.equal(brand.type, "icon");
  assert.equal(brand.sfSymbol, "brand:tile:claude");

  const cursor = ui.brand("cursor");
  assert.equal(cursor.sfSymbol, "brand:cursor");

  const status = ui.status("orbit");
  assert.equal(status.type, "icon");
  assert.equal(status.sfSymbol, "status:orbit");

  const orb = ui.orb({ icon: "play.fill", variant: "amber_solid", actionId: "toggle" });
  assert.equal(orb.type, "button");
  assert.equal(orb.style, "orb_amber_solid");

  const seg = ui.segmented([
    { label: "Live", actionId: "live", active: true },
    { label: "Usage", actionId: "usage", active: false },
  ]);
  assert.equal(seg.type, "hstack");
  assert.equal(seg.children.length, 2);
});

test("createTestPlugin runs lifecycle, actions, events, and renderCard without macOS", () => {
  const plugin = definePlugin({
    initialState: { count: 0, accounts: 0 },
    onMount(ctx) {
      const saved = ctx.storage.get("count");
      if (typeof saved === "number") ctx.setState({ count: saved });
    },
    renderCollapsed(s) {
      return s.count > 0 ? { left: ui.text(String(s.count)), priority: 50 } : null;
    },
    renderCard(s, ctx) {
      return ui.ring(0.5, { label: `${s.count}:${ctx.preferences.suffix ?? "ok"}`, color: "amber" });
    },
    renderExpanded(s, ctx) {
      return ui.text(`Expanded ${s.count} · ${s.accounts} · ${ctx.preferences.suffix ?? "ok"}`, { size: "hero" });
    },
    onAction(id, _payload, ctx) {
      if (id === "inc") {
        const next = ctx.state.count + 1;
        ctx.setState({ count: next });
        ctx.storage.set("count", next);
      }
    },
    onEvent(name, payload, ctx) {
      if (name === "usage" && Array.isArray(payload)) {
        ctx.setState({ accounts: payload.length });
      }
    },
  });

  const harness = createTestPlugin(plugin, { initialStorage: { count: 2 }, preferences: { suffix: "v2" } });
  harness.mount();
  assert.equal(harness.state.count, 2);

  harness.action("inc");
  assert.equal(harness.state.count, 3);
  assert.equal(harness.storage.get("count"), 3);

  harness.event("usage", [{ id: "claude", percentUsed: 64 }]);
  assert.equal(harness.state.accounts, 1);

  const card = harness.renderCard();
  assert.equal(card.type, "ring");
  assert.equal(card.label, "3:v2");

  const expanded = harness.renderExpanded();
  assert.equal(expanded.type, "text");
  assert.equal(expanded.size, "hero");
  assert.equal(expanded.value, "Expanded 3 · 1 · v2");
});

test("simulator page script is valid JavaScript and offers every style", async () => {
  const { SIMULATOR_HTML } = await import("../../cli/bin/simulator.mjs");
  const script = SIMULATOR_HTML.split("<script>")[1].split("</script>")[0];
  assert.doesNotThrow(() => new Function(script));
  for (const style of ["Black:", "Light:", "Color:", "'One ink':"]) assert.ok(script.includes(style), style);
});
