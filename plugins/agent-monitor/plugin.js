function brandForName(raw) {
  const h = String(raw || "").toLowerCase();
  if (h.indexOf("antigravity") !== -1 || h === "agy" || h.indexOf("/agy") !== -1 || h.indexOf("agy ") === 0 || h.indexOf(" agy") !== -1) {
    return { name: "Antigravity", brand: "antigravity", color: "blue" };
  }
  if (h.indexOf("claude") !== -1) return { name: "Claude Code", brand: "claude", color: "amber" };
  if (h.indexOf("codex") !== -1) return { name: "Codex", brand: "codex", color: "green" };
  if (h.indexOf("cursor") !== -1) return { name: "Cursor", brand: "cursor", color: "blue" };
  if (h.indexOf("opencode") !== -1) return { name: "OpenCode", brand: "opencode", color: "purple" };
  if (h === "pi" || h.indexOf("/pi") !== -1 || h.indexOf(" pi") !== -1) return { name: "Pi", brand: "pi", color: "green" };
  if (h.indexOf("aider") !== -1) return { name: "Aider", brand: "opencode", color: "purple" };
  return { name: String(raw || "Agent"), brand: "generic", color: "blue" };
}

function isHelperProcess(proc) {
  const cmd = String((proc && proc.command) || "").toLowerCase();
  const cwd = String((proc && proc.cwd) || "").toLowerCase();
  if (
    cmd.indexOf("--chrome-native-host") !== -1 ||
    cmd.indexOf("chrome-extension://") !== -1 ||
    cmd.indexOf("extension-host") !== -1 ||
    cmd.indexOf("worker-service") !== -1 ||
    cmd.indexOf(" --daemon") !== -1 ||
    cmd.indexOf("serve --service") !== -1 ||
    cmd.indexOf("/plugins/cache/") !== -1 ||
    cmd.indexOf(" helper (") !== -1 ||
    cmd.indexOf(" helper.app/") !== -1 ||
    cmd.indexOf("crashpad") !== -1
  ) {
    return true;
  }
  if (cwd.indexOf("/.claude/chrome") !== -1 || cwd.indexOf("/.claude-mem") !== -1 || cwd.indexOf("/plugins/cache/") !== -1) {
    return true;
  }
  return false;
}

function labelForProcess(proc) {
  return brandForName((proc.name || "") + " " + (proc.command || ""));
}

function brandToken(brand, style) {
  return (style === "Frosted Tiles" ? "brand:tile:" : "brand:") + brand;
}

function statusToken(stateKind, style) {
  if (stateKind === "needs_input") return "status:sonar";
  if (stateKind === "working") return style === "Swiss Hairline" ? "status:dots" : "status:orbit";
  return style === "Frosted Tiles" ? "status:check" : "status:check_muted";
}

function emailForBrand(state, brand) {
  const merged = mergedUsageAccounts(state);
  const found = merged.find(function (u) { return u.brand === brand && u.email; });
  return found ? found.email : null;
}

function mergedUsageAccounts(state) {
  const byId = {};
  const order = [];
  (state.usageAccounts || []).forEach(function (u) {
    byId[u.brand || u.id] = u;
    order.push(u.brand || u.id);
  });
  (state.mcpUsage || []).forEach(function (u) {
    const key = u.brand || u.id;
    if (!byId[key]) order.push(key);
    byId[key] = Object.assign({}, byId[key] || {}, u);
  });
  return order.map(function (k) { return byId[k]; });
}

function buildLiveRows(state, compact) {
  const style = state.visualStyle || "Frosted Tiles";
  const mcp = (state.mcpSessions || []).filter(function (s) { return s.active; });
  const det = state.detected || [];
  const rows = [];

  mcp.forEach(function (s) {
    const info = brandForName(s.agent);
    const kind = s.done ? "ready" : s.needsInput ? "needs_input" : "working";
    const isDim = kind === "ready" && style !== "Frosted Tiles";
    const email = emailForBrand(state, info.brand);
    const labelNode = compact
      ? ui.text(info.name, { size: "xs", weight: "medium", color: isDim ? "muted" : "primary", lines: 1 })
      : ui.vstack({ align: "leading", spacing: 1 }, [
          ui.hstack({ align: "center", spacing: 6 }, [
            ui.text(info.name, { size: "xs", weight: "semibold", color: isDim ? "muted" : "primary", lines: 1 }),
            ui.text(s.message || "", { size: "xs", color: "muted", lines: 1 }),
          ]),
          email ? ui.text(email, { size: "xs", color: "muted", lines: 1 }) : ui.spacer(0),
        ]);
    rows.push(
      ui.hstack({ align: "center", spacing: compact ? 7 : 9 }, [
        ui.icon(brandToken(info.brand, style), { color: isDim ? "muted" : "primary", size: 12 }),
        labelNode,
        ui.spacer(),
        ui.icon(statusToken(kind, style), { size: 13 }),
      ])
    );
  });

  det.forEach(function (d) {
    const brand = d.brand || brandForName(d.agent).brand;
    const kind = d.working ? "working" : "ready";
    const isDim = kind === "ready" && style !== "Frosted Tiles";
    const email = emailForBrand(state, brand);
    const detail = d.workspace + (state.showCpu && d.cpu > 0 ? " · " + String(d.cpu) + "%" : "");
    const labelNode = compact
      ? ui.text(d.agent, { size: "xs", weight: "medium", color: isDim ? "muted" : "primary", lines: 1 })
      : ui.vstack({ align: "leading", spacing: 1 }, [
          ui.hstack({ align: "center", spacing: 6 }, [
            ui.text(d.agent, { size: "xs", weight: "semibold", color: isDim ? "muted" : "primary", lines: 1 }),
            ui.text(detail, { size: "xs", color: "muted", lines: 1 }),
          ]),
          email ? ui.text(email, { size: "xs", color: "muted", lines: 1 }) : ui.spacer(0),
        ]);
    rows.push(
      ui.hstack({ align: "center", spacing: compact ? 7 : 9 }, [
        ui.icon(brandToken(brand, style), { color: isDim ? "muted" : "primary", size: 12 }),
        labelNode,
        ui.spacer(),
        ui.icon(statusToken(kind, style), { size: 13 }),
      ])
    );
  });

  return rows;
}

function buildUsageRows(state) {
  const style = state.visualStyle || "Frosted Tiles";
  const accounts = mergedUsageAccounts(state);
  if (accounts.length === 0) {
    return [
      ui.hstack({ align: "center", spacing: 8 }, [
        ui.icon("sparkles", { color: "muted", size: 12 }),
        ui.text("No AI accounts detected yet · Click Refresh or sign in to a CLI", { size: "xs", color: "muted" }),
      ]),
    ];
  }
  return accounts.map(function (a) {
    const hasQuota = typeof a.percentUsed === "number" && a.percentUsed >= 0;
    const pct = hasQuota ? Math.max(0, Math.min(100, Math.round(a.percentUsed))) : null;
    const barCol = pct === null ? "primary" : (pct >= 90 ? "red" : pct >= 75 ? "amber" : "primary");
    const headerRow = ui.hstack({ align: "center", spacing: 8 }, [
      ui.icon(brandToken(a.brand || "generic", style), { color: "primary", size: 12 }),
      ui.vstack({ align: "leading", spacing: 1 }, [
        ui.hstack({ align: "center", spacing: 5 }, [
          ui.text(a.agent || "Assistant", { size: "xs", weight: "semibold", color: "primary", lines: 1 }),
          a.plan ? ui.text("· " + a.plan, { size: "xs", color: "muted", lines: 1 }) : ui.spacer(0),
        ]),
        ui.text(a.email || "Local account", { size: "xs", color: "muted", lines: 1 }),
      ]),
      ui.spacer(),
      ui.text(a.detail || "", { size: "xs", color: "muted", lines: 1 }),
      pct !== null
        ? ui.text(String(pct) + "%", { size: "xs", weight: "semibold", mono: true, color: barCol })
        : ui.spacer(0),
    ]);
    if (pct === null) {
      return headerRow;
    }
    return ui.vstack({ align: "leading", spacing: 5 }, [
      headerRow,
      ui.progress(pct / 100, { color: barCol }),
    ]);
  });
}

definePlugin({
  initialState: {
    detected: [],
    mcpSessions: [],
    usageAccounts: [],
    mcpUsage: [],
    viewMode: "live",
    showCpu: true,
    visualStyle: "Frosted Tiles",
  },

  onMount(ctx) {
    const prefs = ctx.preferences || {};
    ctx.setState({
      showCpu: prefs.showCpu !== false,
      visualStyle: prefs.visualStyle ? String(prefs.visualStyle) : "Frosted Tiles",
    });
  },

  onEvent(name, payload, ctx) {
    if (name === "usage" && Array.isArray(payload)) {
      ctx.setState({ usageAccounts: payload });
      return;
    }
    if (name !== "processes" || !Array.isArray(payload)) return;
    const prefs = ctx.preferences || {};
    const dedup = {};
    payload.forEach(function (p) {
      if (isHelperProcess(p)) return;
      const info = labelForProcess(p);
      const cpu = Math.round(Number(p.cpu || 0));
      const workspace = p.cwd || p.name || "Local session";
      const key = info.brand + "::" + workspace;
      const candidate = {
        id: "pid-" + String(p.pid),
        agent: info.name,
        brand: info.brand,
        color: info.color,
        workspace: workspace,
        cpu: cpu,
        working: cpu >= 2,
      };
      if (!dedup[key] || candidate.cpu > dedup[key].cpu) {
        dedup[key] = candidate;
      }
    });
    const mapped = Object.keys(dedup)
      .map(function (k) { return dedup[k]; })
      .sort(function (a, b) {
        if (a.working !== b.working) return a.working ? -1 : 1;
        return b.cpu - a.cpu;
      })
      .slice(0, 6);
    ctx.setState({
      detected: mapped,
      showCpu: prefs.showCpu !== false,
      visualStyle: prefs.visualStyle ? String(prefs.visualStyle) : "Frosted Tiles",
    });
  },

  renderCollapsed(state) {
    const mcp = state.mcpSessions || [];
    const det = state.detected || [];
    const needs = mcp.find(function (s) { return s.needsInput && !s.done; });
    if (needs) {
      return {
        left: ui.badge(needs.agent, { color: "amber", pulse: true }),
        right: ui.icon("status:sonar", { size: 13 }),
        priority: 95,
        accentColor: "amber",
      };
    }
    const activeMcp = mcp.find(function (s) { return s.active; });
    if (activeMcp) {
      const col = activeMcp.done ? "green" : "purple";
      return {
        left: ui.badge(activeMcp.agent, { color: col, pulse: !activeMcp.done }),
        right: ui.icon(activeMcp.done ? "status:check" : "status:orbit", { size: 13 }),
        priority: 90,
        accentColor: col,
      };
    }
    if (det.length === 0) return null;
    const workingCount = det.filter(function (d) { return d.working; }).length;
    const leftLabel = det.length === 1 ? det[0].agent : String(det.length) + " AIs";
    return {
      left: ui.badge(leftLabel, { color: workingCount > 0 ? "blue" : "green", pulse: workingCount > 0 }),
      right: ui.icon(workingCount > 0 ? "status:orbit" : "status:check", { size: 13 }),
      priority: 80,
      accentColor: workingCount > 0 ? "blue" : "green",
    };
  },

  renderCard(state) {
    const rows = buildLiveRows(state, true);
    if (rows.length === 0) {
      return ui.hstack({ align: "center", spacing: 6 }, [
        ui.icon("sparkles", { color: "muted", size: 11 }),
        ui.text("No agents active", { size: "xs", color: "muted" }),
      ]);
    }
    return ui.vstack({ align: "leading", spacing: 7 }, rows);
  },

  renderExpanded(state) {
    const isUsage = state.viewMode === "usage";
    const liveRows = buildLiveRows(state, false);
    const liveCount = liveRows.length;

    const headerBar = ui.hstack({ align: "center", spacing: 6 }, [
      ui.button({
        label: liveCount > 0 ? "Live (" + String(liveCount) + ")" : "Live",
        style: isUsage ? "subtle" : "primary",
        actionId: "tab_live",
      }),
      ui.button({
        label: "Usage",
        style: isUsage ? "primary" : "subtle",
        actionId: "tab_usage",
      }),
      ui.spacer(),
      ui.button({ label: "Refresh", icon: "arrow.clockwise", style: "ghost", actionId: "refresh_usage" }),
    ]);

    const bodyRows = isUsage
      ? buildUsageRows(state)
      : (liveRows.length > 0
          ? liveRows
          : [
              ui.hstack({ align: "center", spacing: 8 }, [
                ui.icon("sparkles", { color: "muted", size: 12 }),
                ui.text("No AI assistants running · Switch to Usage to view accounts", { size: "xs", color: "muted" }),
              ]),
            ]);

    return ui.vstack({ align: "leading", spacing: 10 }, [headerBar].concat(bodyRows));
  },

  onAction(actionId, _payload, ctx) {
    if (actionId === "tab_live") ctx.setState({ viewMode: "live" });
    else if (actionId === "tab_usage") ctx.setState({ viewMode: "usage" });
    else if (actionId === "clear") ctx.setState({ mcpSessions: [] });
    else if (actionId === "preferences_changed") {
      const prefs = ctx.preferences || {};
      ctx.setState({
        showCpu: prefs.showCpu !== false,
        visualStyle: prefs.visualStyle ? String(prefs.visualStyle) : "Frosted Tiles",
      });
    }
  },

  onMCP(toolName, args, ctx) {
    if (toolName === "update_usage") {
      const info = brandForName(args.agent || "Claude Code");
      const entry = {
        id: info.brand,
        agent: info.name,
        brand: info.brand,
        email: args.email ? String(args.email) : "",
        plan: args.plan ? String(args.plan) : "",
        percentUsed: typeof args.percentUsed === "number" ? Math.max(0, Math.min(100, args.percentUsed)) : 0,
        detail: args.detail ? String(args.detail) : "",
      };
      const prev = (ctx.state.mcpUsage || []).filter(function (u) { return u.brand !== info.brand; });
      ctx.setState({ mcpUsage: [entry].concat(prev) });
      return { ok: true };
    }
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
