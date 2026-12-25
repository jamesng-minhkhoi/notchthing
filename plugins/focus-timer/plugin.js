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

const PRESETS = [
  { min: 15, label: "Quick Sprint" },
  { min: 25, label: "Deep Work" },
  { min: 45, label: "Flow State" },
  { min: 60, label: "Hour Block" },
];
const BREAK_SEC = 300;
const SAVED = ["phase", "kind", "label", "remainingSec", "totalSec", "spanSec", "endsAt", "doneAt", "focusSec", "focusLabel", "countDay", "count"];

function dayKey(ms) {
  const d = new Date(ms);
  return d.getFullYear() + "-" + (d.getMonth() + 1) + "-" + d.getDate();
}

function fraction(s) {
  return s.totalSec > 0 ? Math.max(0, Math.min(1, s.remainingSec / s.totalSec)) : 1;
}

function todayCount(s) {
  return s.countDay === dayKey(Date.now()) ? s.count : 0;
}

/// Every change a person makes goes through here, so a restart finds the same timer.
function update(ctx, patch) {
  ctx.setState(patch);
  const out = {};
  SAVED.forEach(function (k) { out[k] = ctx.state[k]; });
  ctx.storage.set("timer", out);
}

/// Back to the last focus length, not started.
function ready(ctx) {
  const s = ctx.state;
  update(ctx, { phase: "ready", kind: "focus", label: s.focusLabel, remainingSec: s.focusSec, totalSec: s.focusSec, endsAt: 0, doneAt: 0 });
}

function begin(ctx, kind, sec, label) {
  const patch = { phase: "running", kind: kind, label: label, remainingSec: sec, totalSec: sec, spanSec: sec, endsAt: Date.now() + sec * 1000, doneAt: 0 };
  if (kind === "focus") {
    patch.focusSec = sec;
    patch.focusLabel = label;
  }
  update(ctx, patch);
}

function finish(ctx, at) {
  const s = ctx.state;
  const patch = { phase: "done", remainingSec: 0, endsAt: 0, doneAt: at };
  if (s.kind === "focus") {
    patch.count = s.countDay === dayKey(at) ? s.count + 1 : 1;
    patch.countDay = dayKey(at);
  }
  update(ctx, patch);
}

function toggle(ctx) {
  const s = ctx.state;
  if (s.phase === "running") {
    update(ctx, { phase: "paused", endsAt: 0 });
  } else if (s.phase === "paused") {
    update(ctx, { phase: "running", endsAt: Date.now() + s.remainingSec * 1000 });
  } else if (s.phase === "done") {
    begin(ctx, "focus", s.focusSec, s.focusLabel);
  } else {
    begin(ctx, "focus", s.remainingSec, s.label);
  }
}

definePlugin({
  initialState: {
    phase: "ready", // ready | running | paused | done
    kind: "focus", // focus | break
    label: "Deep Work",
    remainingSec: 1500,
    totalSec: 1500,
    spanSec: 1500,
    endsAt: 0,
    doneAt: 0,
    focusSec: 1500,
    focusLabel: "Deep Work",
    countDay: "",
    count: 0,
  },

  onMount(ctx) {
    const saved = ctx.storage.get("timer");
    if (!saved || !saved.phase) return;
    ctx.setState(saved);
    const now = Date.now();
    if (saved.phase === "running") {
      const left = Math.ceil((saved.endsAt - now) / 1000);
      // It ran out while the app was closed.
      if (left <= 0) finish(ctx, saved.endsAt);
      else ctx.setState({ remainingSec: Math.min(left, saved.totalSec) });
    }
    if (ctx.state.phase === "done" && dayKey(ctx.state.doneAt) !== dayKey(now)) ready(ctx);
  },

  renderCollapsed(state) {
    if (state.phase !== "running" && state.phase !== "paused") return null;
    const paused = state.phase === "paused";
    const color = paused ? "secondary" : "amber";
    return {
      left: ui.icon(paused ? "pause.fill" : "timer", { color: color, size: paused ? 11 : 13 }),
      right: ui.text(formatMMSS(state.remainingSec), { size: "xs", mono: true, color: color }),
      priority: paused ? 60 : 70,
      live: true,
      accentColor: "amber",
    };
  },

  renderCard(state) {
    const done = state.phase === "done";
    const buttons = done && state.kind === "focus"
      ? [
          ui.button({ label: "Again", style: "subtle", actionId: "again" }),
          ui.button({ label: "Break", style: "primary", a11yLabel: "Start a 5 minute break", actionId: "break" }),
        ]
      : done
        ? [ui.button({ label: "Start focus", style: "primary", actionId: "again" })]
        : [
            ui.button({ label: "+5m", style: "subtle", actionId: "add_5m" }),
            ui.button({ label: state.phase === "running" ? "Pause" : state.phase === "paused" ? "Resume" : "Start", style: "primary", actionId: "toggle" }),
          ];
    return ui.vstack({ align: "center", spacing: 10 }, [
      ui.ring(done ? 1 : fraction(state), { label: done ? "Done" : formatMMSS(state.remainingSec), color: done ? "green" : "amber", size: 68 }),
      ui.hstack({ align: "center", spacing: 6 }, buttons),
    ]);
  },

  renderExpanded(state) {
    const running = state.phase === "running";

    if (state.phase === "done") {
      const isFocus = state.kind === "focus";
      const summary = Math.round(state.spanSec / 60) + " min" + (isFocus ? "" : " break") + " · " + todayCount(state) + " today";
      return ui.hstack({ align: "center", spacing: 8 }, [
        ui.vstack({ align: "leading", spacing: 2 }, [
          ui.badge(state.label, { color: "green" }),
          ui.text("Done", { size: "hero", color: "primary", lines: 1 }),
          ui.text(summary, { size: "xs", color: "muted", lines: 1 }),
        ]),
        ui.spacer(),
        ui.hstack({ align: "center", spacing: 8 }, [
          ui.button({ icon: "arrow.counterclockwise", style: "icon_halo", a11yLabel: "Back to choosing a length", actionId: "reset" }),
        ].concat(isFocus
          ? [
              ui.button({ label: "Again", style: "subtle", actionId: "again" }),
              ui.button({ label: "5 min break", style: "primary", actionId: "break" }),
            ]
          : [ui.button({ label: "Start focus", style: "primary", actionId: "again" })])),
      ]);
    }

    const status = running ? "Ends at " + formatETA(state.remainingSec) : state.phase === "paused" ? "Paused" : "Ready";
    const mins = state.totalSec / 60;
    return ui.vstack({ align: "leading", spacing: 12 }, [
      ui.hstack({ align: "center", spacing: 12 }, [
        ui.vstack({ align: "leading", spacing: 2 }, [
          ui.badge(state.label, { color: state.kind === "break" ? "green" : "amber", pulse: running }),
          ui.text(formatMMSS(state.remainingSec), { size: "hero", color: "primary" }),
          ui.text(status, { size: "xs", color: running ? "amber" : "muted" }),
        ]),
        ui.spacer(),
        ui.hstack({ align: "center", spacing: 8 }, [
          ui.button({ label: "+5", style: "orb", a11yLabel: "Add 5 minutes", actionId: "add_5m" }),
          ui.button({ label: "", icon: "arrow.counterclockwise", style: "orb", a11yLabel: "Reset timer", actionId: "reset" }),
          ui.button({
            label: "",
            icon: running ? "pause.fill" : "play.fill",
            style: running ? "orb_amber_solid" : "orb_amber",
            a11yLabel: running ? "Pause timer" : "Start timer",
            actionId: "toggle",
          }),
        ]),
      ]),
      state.phase === "ready"
        ? ui.hstack({ align: "center", spacing: 6 }, PRESETS.map(function (p) {
            return ui.button({ label: p.min + " min", style: "chip", active: p.min === mins, actionId: "preset_" + p.min });
          }))
        : ui.ruler(fraction(state), { ticks: 41, color: "amber" }),
    ]);
  },

  onTick(ctx) {
    const s = ctx.state;
    if (s.phase !== "running") return;
    const next = Math.min(s.remainingSec - 1, Math.ceil((s.endsAt - Date.now()) / 1000));
    if (next > 0) {
      ctx.setState({ remainingSec: next });
      return;
    }
    finish(ctx, Date.now());
    if (s.kind === "break") ctx.notify("Break Over", "Ready for another session.");
    else ctx.notify("Focus Complete", s.label + " finished.");
  },

  onEvent(name, _payload, ctx) {
    if (name === "system:sleep" && ctx.state.phase === "running") toggle(ctx);
  },

  onAction(actionId, _payload, ctx) {
    const s = ctx.state;
    if (actionId === "toggle") toggle(ctx);
    if (actionId === "reset") ready(ctx);
    if (actionId === "again" && s.phase === "done") toggle(ctx);
    if (actionId === "break" && s.phase === "done") begin(ctx, "break", BREAK_SEC, "Break");
    if (actionId === "add_5m" && s.phase !== "done") {
      const next = s.remainingSec + 300;
      update(ctx, {
        remainingSec: next,
        totalSec: Math.max(s.totalSec, next),
        spanSec: s.spanSec + 300,
        endsAt: s.phase === "running" ? Date.now() + next * 1000 : 0,
      });
    }
    // Lengths can only change before the timer starts, so a stray tap never ends a session.
    const preset = s.phase === "ready" && PRESETS.find(function (p) { return actionId === "preset_" + p.min; });
    if (preset) {
      const sec = preset.min * 60;
      update(ctx, { remainingSec: sec, totalSec: sec, focusSec: sec, label: preset.label, focusLabel: preset.label });
    }
  },

  onMCP(toolName, args, ctx) {
    if (toolName !== "start_timer") return;
    const sec = Math.max(60, Math.round((Number(args.minutes) || 25) * 60));
    begin(ctx, "focus", sec, args.label ? String(args.label) : "Focus");
    return { ok: true, remainingSec: sec };
  },
});
