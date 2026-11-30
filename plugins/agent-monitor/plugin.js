function labelForProcess(proc) {
  const hay = ((proc.name || "") + " " + (proc.command || "")).toLowerCase();
  if (hay.indexOf("antigravity") !== -1) return { name: "Antigravity", color: "blue" };
  if (hay.indexOf("claude") !== -1) return { name: "Claude Code", color: "amber" };
  if (hay.indexOf("codex") !== -1) return { name: "Codex CLI", color: "green" };
  if (hay.indexOf("opencode") !== -1) return { name: "OpenCode", color: "purple" };
  if (hay.indexOf("aider") !== -1) return { name: "Aider", color: "purple" };
  return { name: proc.name || "Agent", color: "blue" };
}

definePlugin({
  initialState: {
    detected: [],
    mcpSessions: [],
    showCpu: true,
  },

  onMount(ctx) {
    const prefs = ctx.preferences || {};
    ctx.setState({ showCpu: prefs.showCpu !== false });
  },

  onEvent(name, payload, ctx) {
    if (name !== "processes" || !Array.isArray(payload)) return;
    const prefs = ctx.preferences || {};
    const mapped = payload.slice(0, 6).map(function (p) {
      const info = labelForProcess(p);
      const cpu = Math.round(Number(p.cpu || 0));
      return {
        id: "pid-" + String(p.pid),
        agent: info.name,
        color: info.color,
        workspace: p.cwd || p.name || "Local session",
        cpu: cpu,
        working: cpu >= 2,
      };
    });
    ctx.setState({ detected: mapped, showCpu: prefs.showCpu !== false });
  },

  renderCollapsed(state) {
    const mcp = state.mcpSessions || [];
    const det = state.detected || [];
    const needs = mcp.find(function (s) { return s.needsInput && !s.done; });
    if (needs) {
      return {
        left: ui.badge(needs.agent, { color: "amber", pulse: true }),
        right: ui.text("Needs OK", { size: "xs", mono: true, color: "amber" }),
        priority: 95,
        accentColor: "amber",
      };
    }
    const activeMcp = mcp.find(function (s) { return s.active; });
    if (activeMcp) {
      const col = activeMcp.done ? "green" : "purple";
      return {
        left: ui.badge(activeMcp.agent, { color: col, pulse: !activeMcp.done }),
        right: ui.text(activeMcp.done ? "Done" : Math.round(activeMcp.progress * 100) + "%", {
          size: "xs",
          mono: true,
          color: col,
        }),
        priority: 90,
        accentColor: col,
      };
    }
    if (det.length === 0) return null;
    const workingCount = det.filter(function (d) { return d.working; }).length;
    const leftLabel = det.length === 1 ? det[0].agent : String(det.length) + " AIs";
    return {
      left: ui.badge(leftLabel, { color: workingCount > 0 ? "blue" : "green", pulse: workingCount > 0 }),
      right: ui.text(workingCount > 0 ? "Working" : "Ready", {
        size: "xs",
        mono: true,
        color: workingCount > 0 ? "blue" : "green",
      }),
      priority: 80,
      accentColor: workingCount > 0 ? "blue" : "green",
    };
  },

  renderExpanded(state) {
    const rows = [];
    const mcp = (state.mcpSessions || []).filter(function (s) { return s.active; });
    const det = state.detected || [];

    mcp.forEach(function (s) {
      const col = s.done ? "green" : s.needsInput ? "amber" : "purple";
      const statusTxt = s.done ? "Done" : s.needsInput ? "Needs OK" : Math.round(s.progress * 100) + "%";
      rows.push(
        ui.vstack({ align: "leading", spacing: 6 }, [
          ui.hstack({ align: "center", spacing: 8 }, [
            ui.badge(s.agent, { color: col, pulse: !s.done }),
            ui.text(s.message, { size: "xs", color: "primary", lines: 1 }),
            ui.spacer(),
            ui.text(statusTxt, { size: "xs", mono: true, color: col }),
          ]),
          ui.progress(s.progress, { color: col }),
        ])
      );
    });

    det.forEach(function (d) {
      const detail = d.workspace + (state.showCpu ? " · " + String(d.cpu) + "% CPU" : "");
      rows.push(
        ui.hstack({ align: "center", spacing: 8 }, [
          ui.badge(d.agent, { color: d.color, pulse: d.working }),
          ui.text(detail, { size: "xs", color: "secondary", lines: 1 }),
          ui.spacer(),
          ui.text(d.working ? "Working" : "Ready", {
            size: "xs",
            mono: true,
            color: d.working ? "blue" : "green",
          }),
        ])
      );
    });

    if (rows.length === 0) {
      return ui.hstack({ align: "center", spacing: 8 }, [
        ui.icon("sparkles", { color: "muted", size: 12 }),
        ui.text("No AI agents running · Auto-detect & Local MCP ready", { size: "xs", color: "muted" }),
      ]);
    }

    rows.push(
      ui.hstack({ align: "center", spacing: 6 }, [
        ui.text(String(mcp.length + det.length) + " active · Local MCP :41920", { size: "xs", color: "muted", mono: true }),
        ui.spacer(),
        mcp.length > 0 ? ui.button({ label: "Clear MCP", style: "ghost", actionId: "clear" }) : ui.spacer(),
      ])
    );

    return ui.vstack({ align: "leading", spacing: 8 }, rows);
  },

  onAction(actionId, _payload, ctx) {
    if (actionId === "clear") {
      ctx.setState({ mcpSessions: [] });
    } else if (actionId === "preferences_changed") {
      const prefs = ctx.preferences || {};
      ctx.setState({ showCpu: prefs.showCpu !== false });
    }
  },

  onMCP(toolName, args, ctx) {
    if (toolName !== "update_status") return;
    const agent = args.agent ? String(args.agent) : "Claude Code";
    const progress = typeof args.progress === "number" ? Math.max(0, Math.min(1, args.progress)) : 0.5;
    const done = Boolean(args.done) || progress >= 1;
    const needsInput = Boolean(args.needsInput) && !done;
    const message = String(args.message || "Working...");
    const prev = (ctx.state.mcpSessions || []).filter(function (s) { return s.agent !== agent; });
    const next = [{ active: true, agent: agent, message: message, progress: progress, done: done, needsInput: needsInput }].concat(prev);
    ctx.setState({ mcpSessions: next });
    if (done) ctx.notify(agent + " Finished", message);
    if (needsInput) ctx.notify(agent + " Needs Approval", message);
    return { ok: true, done: done, needsInput: needsInput };
  },
});
