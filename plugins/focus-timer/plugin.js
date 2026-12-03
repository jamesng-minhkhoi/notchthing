function formatMMSS(sec) {
  const clamped = Math.max(0, Math.floor(sec));
  const m = Math.floor(clamped / 60);
  const s = clamped % 60;
  return String(m) + ":" + (s < 10 ? "0" + String(s) : String(s));
}

function formatETA(sec) {
  const d = new Date(Date.now() + Math.max(0, Math.floor(sec)) * 1000);
  const h = d.getHours();
  const m = d.getMinutes();
  return (h < 10 ? "0" + h : String(h)) + ":" + (m < 10 ? "0" + m : String(m));
}

definePlugin({
  initialState: {
    remainingSec: 1500,
    totalSec: 1500,
    running: false,
    endsAt: 0,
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

  renderCard(state) {
    const pct = state.totalSec > 0 ? Math.max(0, Math.min(1, state.remainingSec / state.totalSec)) : 1;
    return ui.vstack({ align: "center", spacing: 10 }, [
      ui.ring(pct, { label: formatMMSS(state.remainingSec), color: "amber", size: 68 }),
      ui.hstack({ align: "center", spacing: 6 }, [
        ui.button({ label: "+5m", style: "subtle", actionId: "add_5m" }),
        ui.button({ label: state.running ? "Pause" : "Start", style: "primary", actionId: "toggle" }),
      ]),
    ]);
  },

  renderExpanded(state) {
    const pct = state.totalSec > 0 ? Math.max(0, Math.min(1, state.remainingSec / state.totalSec)) : 1;
    const totalMins = Math.round((state.totalSec || 1500) / 60);
    const etaText = (state.running ? "Running · Ends at " : "Ends at ") + formatETA(state.remainingSec);

    return ui.vstack({ align: "leading", spacing: 12 }, [
      ui.hstack({ align: "center", spacing: 12 }, [
        ui.vstack({ align: "leading", spacing: 2 }, [
          ui.hstack({ align: "center", spacing: 6 }, [
            ui.badge(state.label || "Deep Work", { color: "amber", pulse: state.running }),
          ]),
          ui.text(formatMMSS(state.remainingSec), { size: "hero", color: "primary" }),
          ui.text(etaText, { size: "xs", color: "amber" }),
        ]),
        ui.spacer(),
        ui.hstack({ align: "center", spacing: 8 }, [
          ui.button({ label: "+5", style: "orb", actionId: "add_5m" }),
          ui.button({ label: "", icon: "arrow.counterclockwise", style: "orb", a11yLabel: "Reset timer", actionId: "reset" }),
          ui.button({
            label: "",
            icon: state.running ? "pause.fill" : "play.fill",
            style: state.running ? "orb_amber_solid" : "orb_amber",
            a11yLabel: state.running ? "Pause timer" : "Start timer",
            actionId: "toggle",
          }),
        ]),
      ]),
      ui.vstack({ align: "leading", spacing: 4 }, [
        ui.ruler(pct, { ticks: 41, color: "amber" }),
        ui.hstack({ align: "center", spacing: 0 }, [
          ui.button({ label: "15m", style: totalMins === 15 ? "text_active" : "text_muted", actionId: "preset_15" }),
          ui.spacer(),
          ui.button({ label: "25m", style: totalMins === 25 ? "text_active" : "text_muted", actionId: "preset_25" }),
          ui.spacer(),
          ui.button({ label: "45m", style: totalMins === 45 ? "text_active" : "text_muted", actionId: "preset_45" }),
          ui.spacer(),
          ui.button({ label: "60m", style: totalMins === 60 ? "text_active" : "text_muted", actionId: "preset_60" }),
        ]),
      ]),
    ]);
  },

  onTick(ctx) {
    if (!ctx.state.running) return;
    const wallRemaining = ctx.state.endsAt
      ? Math.ceil((ctx.state.endsAt - Date.now()) / 1000)
      : ctx.state.remainingSec - 1;
    const next = Math.min(ctx.state.remainingSec - 1, wallRemaining);
    if (next <= 0) {
      ctx.setState({ remainingSec: 0, running: false, endsAt: 0 });
      ctx.notify("Focus Complete", ctx.state.label + " finished.");
    } else {
      ctx.setState({ remainingSec: next });
    }
  },

  onEvent(name, _payload, ctx) {
    if (name === "system:sleep" && ctx.state.running) {
      ctx.setState({ running: false, endsAt: 0 });
    }
  },

  onAction(actionId, _payload, ctx) {
    if (actionId === "toggle") {
      const nextRunning = !ctx.state.running;
      ctx.setState({
        running: nextRunning,
        endsAt: nextRunning ? Date.now() + ctx.state.remainingSec * 1000 : 0,
      });
    }
    if (actionId === "add_5m") {
      const next = ctx.state.remainingSec + 300;
      ctx.setState({
        remainingSec: next,
        totalSec: Math.max(ctx.state.totalSec || 1500, next),
        endsAt: ctx.state.running ? Date.now() + next * 1000 : 0,
      });
    }
    if (actionId === "reset") {
      ctx.setState({ remainingSec: ctx.state.totalSec || 1500, running: false, endsAt: 0 });
    }
    if (actionId === "preset_15") ctx.setState({ remainingSec: 900, totalSec: 900, running: false, endsAt: 0, label: "Quick Sprint" });
    if (actionId === "preset_25") ctx.setState({ remainingSec: 1500, totalSec: 1500, running: false, endsAt: 0, label: "Deep Work" });
    if (actionId === "preset_45") ctx.setState({ remainingSec: 2700, totalSec: 2700, running: false, endsAt: 0, label: "Flow State" });
    if (actionId === "preset_60") ctx.setState({ remainingSec: 3600, totalSec: 3600, running: false, endsAt: 0, label: "Hour Block" });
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
        endsAt: Date.now() + sec * 1000,
      });
      return { ok: true, remainingSec: sec };
    }
  },
});
