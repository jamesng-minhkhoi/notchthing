function formatMMSS(totalSec) {
  const clamped = Math.max(0, Math.floor(totalSec));
  const mins = Math.floor(clamped / 60);
  const secs = clamped % 60;
  return mins + ":" + (secs < 10 ? "0" + secs : "" + secs);
}

definePlugin({
  initialState: {
    remainingSec: 1500,
    running: false,
    label: "Deep Work",
  },

  renderCollapsed(state) {
    if (!state.running) return null;
    return {
      left: ui.icon("timer", { color: "amber", size: 13 }),
      right: ui.text(formatMMSS(state.remainingSec), {
        size: "xs",
        mono: true,
        color: "amber",
      }),
      priority: 70,
    };
  },

  renderExpanded(state) {
    return ui.hstack({ align: "center", spacing: 12 }, [
      ui.vstack({ align: "leading", spacing: 2 }, [
        ui.text(state.label, { size: "xs", color: "amber", weight: "medium" }),
        ui.text(formatMMSS(state.remainingSec), {
          size: "xl",
          mono: true,
          weight: "medium",
          color: "primary",
        }),
      ]),
      ui.spacer(),
      ui.button({ label: "+5m", style: "subtle", actionId: "add_5m" }),
      ui.button({
        label: state.running ? "Pause" : "Start",
        style: "primary",
        actionId: "toggle",
      }),
    ]);
  },

  onTick(ctx) {
    if (!ctx.state.running) return;
    if (ctx.state.remainingSec <= 1) {
      ctx.setState({ remainingSec: 0, running: false });
      ctx.notify("Focus Session Complete", ctx.state.label + " finished.");
    } else {
      ctx.setState({ remainingSec: ctx.state.remainingSec - 1 });
    }
  },

  onAction(actionId, _payload, ctx) {
    if (actionId === "toggle") {
      ctx.setState({ running: !ctx.state.running });
    } else if (actionId === "add_5m") {
      ctx.setState({ remainingSec: ctx.state.remainingSec + 300 });
    } else if (actionId === "reset") {
      ctx.setState({ remainingSec: 1500, running: false });
    }
  },

  onMCP(toolName, args, ctx) {
    if (toolName === "start_timer") {
      const minutes = Number(args.minutes || 25);
      ctx.setState({
        remainingSec: Math.max(60, Math.round(minutes * 60)),
        label: args.label ? String(args.label) : "Focus",
        running: true,
      });
      return { ok: true, remainingSec: ctx.state.remainingSec };
    }
    return { ok: false, error: "Unknown tool: " + toolName };
  },
});
