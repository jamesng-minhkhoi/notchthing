function formatMMSS(sec) {
  const clamped = Math.max(0, Math.floor(sec));
  const m = Math.floor(clamped / 60);
  const s = clamped % 60;
  return String(m) + ":" + (s < 10 ? "0" + String(s) : String(s));
}

definePlugin({
  initialState: {
    remainingSec: 1500,
    totalSec: 1500,
    running: false,
    label: "Deep Work",
  },

  renderCollapsed(state) {
    if (!state.running) return null;
    return {
      left: ui.icon("timer", { color: "amber", size: 13 }),
      right: ui.text(formatMMSS(state.remainingSec), { size: "xs", mono: true, color: "amber" }),
      priority: 70,
      accentColor: "amber",
    };
  },

  renderExpanded(state) {
    const pct = state.totalSec > 0 ? Math.max(0, Math.min(1, state.remainingSec / state.totalSec)) : 1;
    return ui.vstack({ align: "center", spacing: 10 }, [
      ui.ring(pct, { label: formatMMSS(state.remainingSec), color: "amber", size: 68 }),
      ui.hstack({ align: "center", spacing: 6 }, [
        ui.button({ label: "+5m", style: "subtle", actionId: "add_5m" }),
        ui.button({ label: state.running ? "Pause" : "Start", style: "primary", actionId: "toggle" }),
      ]),
    ]);
  },

  onTick(ctx) {
    if (!ctx.state.running) return;
    if (ctx.state.remainingSec <= 1) {
      ctx.setState({ remainingSec: 0, running: false });
      ctx.notify("Focus Complete", ctx.state.label + " finished.");
    } else {
      ctx.setState({ remainingSec: ctx.state.remainingSec - 1 });
    }
  },

  onEvent(name, _payload, ctx) {
    if (name === "system:sleep" && ctx.state.running) {
      ctx.setState({ running: false });
    }
  },

  onAction(actionId, _payload, ctx) {
    if (actionId === "toggle") ctx.setState({ running: !ctx.state.running });
    if (actionId === "add_5m") {
      const next = ctx.state.remainingSec + 300;
      ctx.setState({ remainingSec: next, totalSec: Math.max(ctx.state.totalSec || 1500, next) });
    }
  },

  onMCP(toolName, args, ctx) {
    if (toolName === "start_timer") {
      const minutes = Number(args.minutes || 25);
      const sec = Math.max(60, Math.round(minutes * 60));
      ctx.setState({
        remainingSec: sec,
        totalSec: sec,
        label: args.label ? String(args.label) : "Focus",
        running: true,
      });
      return { ok: true, remainingSec: sec };
    }
  },
});
