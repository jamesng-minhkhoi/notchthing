function brandForName(raw) {
  const h = String(raw || "").toLowerCase();
  if (h.indexOf("antigravity") !== -1 || h === "agy" || h.indexOf("/agy") !== -1 || h.indexOf("agy ") === 0 || h.indexOf(" agy") !== -1) {
    return { name: "Antigravity", brand: "antigravity", color: "blue" };
  }
  if (h.indexOf("claude") !== -1) return { name: "Claude Code", brand: "claude", color: "amber" };
  if (h.indexOf("codex") !== -1) return { name: "Codex", brand: "codex", color: "primary" };
  if (h.indexOf("cursor") !== -1) return { name: "Cursor", brand: "cursor", color: "primary" };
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

function brandToken(brand) {
  return "brand:" + brand;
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

function activityButtonFor(brand) {
  return ui.button({
    label: "Activity",
    icon: "square.grid.3x3.fill",
    style: "subtle",
    a11yLabel: "Inspect activity heatmap",
    actionId: "open_activity",
    payload: { brand: brand },
  });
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
    if (compact) {
      rows.push(
        ui.hstack({ align: "center", spacing: 7 }, [
          ui.icon(brandToken(info.brand, style), { color: isDim ? "muted" : "primary", size: 12 }),
          ui.text(info.name, { size: "xs", weight: "medium", color: isDim ? "muted" : "primary", lines: 1 }),
          ui.spacer(),
          ui.icon(statusToken(kind, style), { size: 13 }),
        ])
      );
      return;
    }
    const rowKey = "live-mcp-" + info.brand;
    const isExpanded = state.expandedRowId === rowKey;
    const mcpDetail = isExpanded
      ? ui.hstack({ align: "center", spacing: 8 }, [
          ui.text("MCP · " + (s.message || kind), { size: "xs", mono: true, color: "muted", lines: 1 }),
          ui.spacer(),
          ui.text(kind === "working" ? "Working" : "Idle", { size: "xs", mono: true, color: "secondary" }),
        ])
      : null;
    rows.push(
      ui.hoverRow({
        spacing: 9,
        tapActionId: "toggle_expand",
        tapPayload: { id: rowKey },
        content: [
          ui.icon(brandToken(info.brand), { color: isDim ? "muted" : "primary", size: 13 }),
          ui.vstack({ align: "leading", spacing: 1 }, [
            ui.hstack({ align: "center", spacing: 6 }, [
              ui.text(info.name, { size: "xs", weight: "semibold", color: isDim ? "muted" : "primary", lines: 1 }),
              ui.text(s.message || "", { size: "xs", color: "muted", lines: 1 }),
            ]),
            email ? ui.text(email, { size: "xs", color: "muted", lines: 1 }) : ui.spacer(0),
          ]),
        ],
        trailing: ui.icon(statusToken(kind, style), { size: 13 }),
        actions: [activityButtonFor(info.brand)],
        detail: mcpDetail,
      })
    );
  });

  det.forEach(function (d) {
    const brand = d.brand || brandForName(d.agent).brand;
    const kind = d.working ? "working" : "ready";
    const isDim = kind === "ready" && style !== "Frosted Tiles";
    const email = emailForBrand(state, brand);
    const detailLine = d.workspace;
    if (compact) {
      rows.push(
        ui.hstack({ align: "center", spacing: 7 }, [
          ui.icon(brandToken(brand), { color: isDim ? "muted" : "primary", size: 13 }),
          ui.text(d.agent, { size: "xs", weight: "medium", color: isDim ? "muted" : "primary", lines: 1 }),
          ui.spacer(),
          ui.icon(statusToken(kind, style), { size: 13 }),
        ])
      );
      return;
    }
    const rowKey = "live-" + d.id;
    const isExpanded = state.expandedRowId === rowKey;
    const acc = mergedUsageAccounts(state).find(function (u) { return (u.brand || u.id) === brand; });
    const todayCount = acc && typeof acc.sessionsToday === "number" ? acc.sessionsToday : 0;
    const pidLabel = d.pid ? "PID " + String(d.pid) : "Local";
    const cpuLabel = "CPU " + String(d.cpu || 0) + "%";
    const statusRight = (d.working ? "Working" : "Idle") + (todayCount > 0 ? " · " + String(todayCount) + " today" : "");
    const expandedDetail = isExpanded
      ? ui.hstack({ align: "center", spacing: 8 }, [
          ui.text(pidLabel + " · " + cpuLabel, { size: "xs", mono: true, color: "muted", lines: 1 }),
          ui.spacer(),
          ui.text(statusRight, { size: "xs", mono: true, color: "secondary" }),
        ])
      : null;
    rows.push(
      ui.hoverRow({
        spacing: 9,
        tapActionId: "toggle_expand",
        tapPayload: { id: rowKey },
        content: [
          ui.icon(brandToken(brand), { color: isDim ? "muted" : "primary", size: 13 }),
          ui.vstack({ align: "leading", spacing: 1 }, [
            ui.hstack({ align: "center", spacing: 6 }, [
              ui.text(d.agent, { size: "xs", weight: "semibold", color: isDim ? "muted" : "primary", lines: 1 }),
              ui.text(detailLine, { size: "xs", color: "muted", lines: 1 }),
            ]),
            email ? ui.text(email, { size: "xs", color: "muted", lines: 1 }) : ui.spacer(0),
          ]),
        ],
        trailing: ui.icon(statusToken(kind, style), { size: 13 }),
        actions: [activityButtonFor(brand)],
        detail: expandedDetail,
      })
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
    const brand = a.brand || a.id || "generic";
    const info = brandForName(brand);
    const hasQuota = typeof a.percentUsed === "number" && a.percentUsed >= 0;
    const pct = hasQuota ? Math.max(0, Math.min(100, Math.round(a.percentUsed))) : null;
    const barCol = pct === null ? info.color : (pct >= 90 ? "red" : pct >= 75 ? "amber" : info.color);
    const rowKey = "usage-" + brand;
    const isExpanded = state.expandedRowId === rowKey;

    const restTrailing = pct !== null
      ? ui.hstack({ align: "center", spacing: 5 }, [
          ui.text(String(pct) + "%", { size: "xs", weight: "semibold", mono: true, color: barCol }),
          a.detail ? ui.text("· " + a.detail, { size: "xs", mono: true, color: "muted", lines: 1 }) : ui.spacer(0),
        ])
      : ui.text(a.detail || "Ready", { size: "xs", mono: true, color: "muted", lines: 1 });

    const today = typeof a.sessionsToday === "number" ? a.sessionsToday : 0;
    const streak = typeof a.streakDays === "number" ? a.streakDays : 0;
    const month = typeof a.sessionsLast30d === "number" ? a.sessionsLast30d : 0;
    const usageDetail = isExpanded
      ? ui.hstack({ align: "center", spacing: 8 }, [
          ui.text("Today " + String(today) + " · 30d " + String(month), { size: "xs", mono: true, color: "muted" }),
          ui.spacer(),
          ui.text(String(streak) + "d streak", { size: "xs", mono: true, color: "secondary" }),
        ])
      : null;

    const row = ui.hoverRow({
      spacing: 9,
      tapActionId: "toggle_expand",
      tapPayload: { id: rowKey },
      content: [
        ui.icon(brandToken(brand), { color: "primary", size: 13 }),
        ui.vstack({ align: "leading", spacing: 1 }, [
          ui.hstack({ align: "center", spacing: 5 }, [
            ui.text(a.agent || "Assistant", { size: "xs", weight: "semibold", color: "primary", lines: 1 }),
            a.plan ? ui.text("· " + a.plan, { size: "xs", color: "muted", lines: 1 }) : ui.spacer(0),
          ]),
          ui.text(a.email || "Local account", { size: "xs", color: "muted", lines: 1 }),
        ]),
      ],
      trailing: restTrailing,
      actions: [activityButtonFor(brand)],
      detail: usageDetail,
    });

    const parts = [row];
    if (pct !== null) {
      parts.push(
        ui.hstack({ align: "center", spacing: 0 }, [
          ui.spacer(38),
          ui.progress(pct / 100, { color: barCol }),
        ])
      );
    }
    return parts.length === 1 ? row : ui.vstack({ align: "leading", spacing: 4 }, parts);
  });
}

function buildActivityDetail(state) {
  const style = state.visualStyle || "Frosted Tiles";
  const brand = state.inspectBrand;
  const accounts = mergedUsageAccounts(state);
  const acc = accounts.find(function (u) { return (u.brand || u.id) === brand; });
  const info = brandForName(brand);
  const name = (acc && acc.agent) || info.name;
  const plan = (acc && acc.plan) || "Local";
  const email = (acc && acc.email) || "Local account";
  const hasQuota = acc && typeof acc.percentUsed === "number" && acc.percentUsed >= 0;
  const pct = hasQuota ? Math.max(0, Math.min(100, Math.round(acc.percentUsed))) : null;
  const barCol = pct === null ? info.color : (pct >= 90 ? "red" : pct >= 75 ? "amber" : info.color);
  const today = (acc && typeof acc.sessionsToday === "number") ? acc.sessionsToday : 0;
  const streak = (acc && typeof acc.streakDays === "number") ? acc.streakDays : 0;
  const month = (acc && typeof acc.sessionsLast30d === "number") ? acc.sessionsLast30d : 0;
  const counts = (acc && Array.isArray(acc.dailyCounts) && acc.dailyCounts.length > 0)
    ? acc.dailyCounts
    : new Array(182).fill(0);
  const labels = (acc && Array.isArray(acc.dailyLabels)) ? acc.dailyLabels : [];

  const header = ui.hstack({ align: "center", spacing: 8 }, [
    ui.button({
      icon: "chevron.left",
      style: "icon_halo",
      a11yLabel: "Back to agents",
      actionId: "close_activity",
    }),
    ui.vstack({ align: "leading", spacing: 2 }, [
      ui.hstack({ align: "center", spacing: 6 }, [
        ui.icon(brandToken(brand, style), { color: "primary", size: 12 }),
        ui.text(name, { size: "sm", weight: "semibold", color: "primary", lines: 1 }),
        ui.text("· " + plan, { size: "xs", color: "muted", lines: 1 }),
      ]),
      ui.button({
        label: state.copiedEmail ? "Copied" : email,
        icon: state.copiedEmail ? "checkmark" : "doc.on.doc",
        style: "ghost",
        size: "xs",
        color: state.copiedEmail ? "green" : undefined,
        a11yLabel: "Copy account",
        actionId: "copy_email",
        payload: { email: email },
      }),
    ]),
    ui.spacer(),
    ui.button({
      icon: "arrow.clockwise",
      style: "icon_halo",
      a11yLabel: "Refresh usage",
      actionId: "refresh_usage",
    }),
  ]);

  const sections = [header];

  if (pct !== null) {
    sections.push(
      ui.vstack({ align: "leading", spacing: 5 }, [
        ui.hstack({ align: "center", spacing: 6 }, [
          ui.text("Current session", { size: "xs", weight: "medium", color: "primary" }),
          ui.spacer(),
          ui.text(String(pct) + "% used" + (acc.detail ? " · " + acc.detail : ""), {
            size: "xs",
            mono: true,
            color: "muted",
          }),
        ]),
        ui.progress(pct / 100, { color: barCol }),
      ])
    );
  }

  sections.push(
    ui.vstack({ align: "leading", spacing: 6 }, [
      ui.hstack({ align: "center", spacing: 6 }, [
        ui.text("Activity · Last 26 weeks", { size: "xs", weight: "semibold", color: "secondary" }),
        ui.spacer(),
        ui.text("Click a day to pin", { size: "xs", mono: true, color: "muted" }),
      ]),
      ui.heatmap(counts, {
        rows: 7,
        color: info.color,
        cellSize: 10,
        spacing: 2.5,
        todayIndex: counts.length - 1,
        cellLabels: labels,
      }),
    ])
  );

  sections.push(
    ui.text("Today " + String(today) + " · Streak " + String(streak) + "d · 30d " + String(month), {
      size: "xs",
      mono: true,
      color: "secondary",
      lines: 1,
    })
  );

  return ui.vstack({ align: "leading", spacing: 11 }, sections);
}

definePlugin({
  initialState: {
    detected: [],
    mcpSessions: [],
    usageAccounts: [],
    mcpUsage: [],
    viewMode: "live",
    inspectBrand: null,
    expandedRowId: null,
    copiedEmail: false,
    copiedUntil: 0,
    refreshing: false,
    refreshStartedAt: 0,
    refreshDoneUntil: 0,
    showCpu: true,
    visualStyle: "Frosted Tiles",
  },

  onTick(ctx) {
    const s = ctx && ctx.state;
    if (!s) return;
    const now = Date.now();
    let patch = null;
    if (s.refreshing && s.refreshStartedAt > 0 && now - s.refreshStartedAt >= 5000) {
      patch = patch || {};
      patch.refreshing = false;
      patch.refreshStartedAt = 0;
    }
    if (s.refreshDoneUntil > 0 && now >= s.refreshDoneUntil) {
      patch = patch || {};
      patch.refreshDoneUntil = 0;
    }
    if (s.copiedUntil > 0 && now >= s.copiedUntil) {
      patch = patch || {};
      patch.copiedEmail = false;
      patch.copiedUntil = 0;
    }
    if (patch) ctx.setState(patch);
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
      const wasRefreshing = Boolean(ctx.state.refreshing);
      ctx.setState({
        usageAccounts: payload,
        refreshing: false,
        refreshStartedAt: 0,
        refreshDoneUntil: wasRefreshing ? Date.now() + 1400 : (ctx.state.refreshDoneUntil || 0),
      });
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
        pid: p.pid,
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
    if (state.inspectBrand) {
      return buildActivityDetail(state);
    }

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
      ui.button({
        label: state.refreshing ? "Syncing" : (state.refreshDoneUntil > 0 ? "Synced" : "Refresh"),
        icon: state.refreshDoneUntil > 0 ? "checkmark" : "arrow.clockwise",
        style: state.refreshing || state.refreshDoneUntil > 0 ? "primary" : "ghost",
        color: state.refreshing ? "amber" : (state.refreshDoneUntil > 0 ? "green" : undefined),
        active: Boolean(state.refreshing || state.refreshDoneUntil > 0),
        actionId: "refresh_usage",
      }),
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

    return ui.vstack({ align: "leading", spacing: 8 }, [headerBar].concat(bodyRows));
  },

  onAction(actionId, payload, ctx) {
    if (actionId === "tab_live") ctx.setState({ viewMode: "live", inspectBrand: null, expandedRowId: null, copiedEmail: false });
    else if (actionId === "tab_usage") ctx.setState({ viewMode: "usage", inspectBrand: null, expandedRowId: null, copiedEmail: false });
    else if (actionId === "open_activity" && payload && payload.brand) {
      ctx.setState({ inspectBrand: String(payload.brand), copiedEmail: false });
    } else if (actionId === "close_activity") {
      ctx.setState({ inspectBrand: null, copiedEmail: false });
    } else if (actionId === "toggle_expand" && payload && payload.id) {
      const next = ctx.state.expandedRowId === String(payload.id) ? null : String(payload.id);
      ctx.setState({ expandedRowId: next });
    } else if (actionId === "copy_email" && payload && payload.email) {
      if (ctx.clipboard && typeof ctx.clipboard.writeText === "function") {
        ctx.clipboard.writeText(String(payload.email));
      }
      ctx.setState({ copiedEmail: true, copiedUntil: Date.now() + 1400 });
    } else if (actionId === "refresh_usage") {
      ctx.setState({ refreshing: true, refreshStartedAt: Date.now(), refreshDoneUntil: 0 });
    } else if (actionId === "clear") ctx.setState({ mcpSessions: [] });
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
