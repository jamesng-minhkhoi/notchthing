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

/// Keyed by agent name: some agents share a brand mark (Aider and OpenCode).
function mergedUsageAccounts(state) {
  const byId = {};
  const order = [];
  (state.usageAccounts || []).forEach(function (u) {
    byId[u.agent] = u;
    order.push(u.agent);
  });
  (state.mcpUsage || []).forEach(function (u) {
    const key = u.agent;
    if (!byId[key]) order.push(key);
    // Fields the agent left out keep what the scan found.
    const merged = Object.assign({}, byId[key] || {});
    Object.keys(u).forEach(function (f) { if (u[f] !== "" && u[f] !== null) merged[f] = u[f]; });
    byId[key] = merged;
  });
  return order.map(function (k) { return byId[k]; });
}

function activityButtonFor(agent) {
  return ui.button({
    label: "Activity",
    icon: "square.grid.3x3.fill",
    style: "subtle",
    a11yLabel: "Inspect activity heatmap",
    actionId: "open_activity",
    payload: { agent: agent },
  });
}

const NB = "\u00a0";
function shortSpan(ms) {
  const m = Math.max(1, Math.round(ms / 60000));
  if (m < 60) return m + "m";
  const h = Math.floor(m / 60);
  if (h < 24) return h + "h" + NB + (m % 60) + "m";
  return Math.floor(h / 24) + "d" + NB + (h % 24) + "h";
}

const HOUR = 3600000;

function liveLimitsFooter(state, acc, left) {
  const canGoLive = acc.brand === "claude" && Array.isArray(acc.limits) && !state.liveLimits;
  if (!canGoLive) return left ? ui.text(left, { size: "xs", color: "muted", lines: 1 }) : null;
  return ui.hstack({ align: "center", spacing: 8 }, [
    ui.text(left || "", { size: "xs", color: "muted", lines: 1 }),
    ui.spacer(),
    ui.button({
      label: "Keep limits live…",
      style: "subtle",
      a11yLabel: "Open options to keep Claude limits live",
      actionId: "open_options",
    }),
  ]);
}

/// How old the shown limits are, once that is worth saying.
function limitsAge(acc) {
  const now = Date.now();
  const times = ((acc && acc.limits) || []).filter(function (l) {
    return l.updatedAt && !(l.resetsAt && l.resetsAt <= now);
  }).map(function (l) { return l.updatedAt; });
  const age = times.length ? now - Math.min.apply(null, times) : 0;
  return age >= HOUR ? "Updated " + shortSpan(age).split(NB)[0] + " ago" : "";
}

function limitRows(acc) {
  const a = acc || {};
  const now = Date.now();
  let limits = Array.isArray(a.limits) ? a.limits : [];
  // Agents can push one plain percentage over MCP instead.
  if (limits.length === 0 && typeof a.percentUsed === "number") {
    limits = [{ label: "Usage", percentUsed: a.percentUsed, note: a.usageDetail }];
  }
  return limits.map(function (l) {
    const left = l.resetsAt ? l.resetsAt - now : null;
    const known = left === null || left > 0;
    const pct = Math.max(0, Math.min(100, Math.round(l.percentUsed)));
    const col = pct >= 90 ? "red" : pct >= 75 ? "amber" : "primary";
    const note = left ? "resets in " + shortSpan(left) : l.note;
    const right = known
      ? [ui.text(pct + "% used", { size: "xs", weight: "medium", mono: true, color: col, lines: 1 })]
          .concat(note ? [ui.text("· " + note, { size: "xs", mono: true, color: "muted", lines: 1 })] : [])
      : [ui.text("Reset since last check", { size: "xs", mono: true, color: "muted", lines: 1 })];
    const head = ui.hstack({ align: "center", spacing: 6 }, [
      ui.text(l.label, { size: "xs", weight: "medium", color: "primary", lines: 1 }),
      ui.spacer(),
    ].concat(right));
    return ui.vstack({ align: "leading", spacing: 5 }, known ? [head, ui.progress(pct / 100, { color: col })] : [head]);
  });
}

/// The limit closest to running out, once it is worth a warning. Ones that have already reset don't count.
function tightLimit(acc) {
  const now = Date.now();
  return ((acc && acc.limits) || []).filter(function (l) {
    return l.percentUsed >= 75 && !(l.resetsAt && l.resetsAt <= now);
  }).sort(function (a, b) { return b.percentUsed - a.percentUsed; })[0];
}

/// One alert per limit until it resets, remembered across restarts.
function alertLimits(accounts, ctx) {
  const now = Date.now();
  const before = ctx.storage.get("limitAlerts") || {};
  const sent = {};
  Object.keys(before).forEach(function (k) { if (before[k] > now) sent[k] = before[k]; });
  let changed = false;
  accounts.forEach(function (acc) {
    (acc.limits || []).forEach(function (l) {
      const key = acc.agent + " " + l.label;
      if (l.percentUsed < 90 || !(l.resetsAt > now) || sent[key]) return;
      sent[key] = l.resetsAt;
      changed = true;
      ctx.notify(acc.agent + ": " + Math.round(l.percentUsed) + "% used", l.label + " limit resets in " + shortSpan(l.resetsAt - now) + ".");
    });
  });
  if (changed) ctx.storage.set("limitAlerts", sent);
}

function sessionCounts(acc) {
  const a = acc || {};
  const today = a.sessionsToday || 0;
  return today + (today === 1 ? " session" : " sessions") + " today · " + (a.sessionsLast30d || 0) + " in 30 days";
}

/// The Overview card: one compact line per running session.
function buildCardRows(state) {
  const style = state.visualStyle || "Frosted Tiles";
  function row(name, brand, kind) {
    const isDim = kind === "ready" && style !== "Frosted Tiles";
    return ui.hstack({ align: "center", spacing: 7 }, [
      ui.icon(brandToken(brand), { color: isDim ? "muted" : "primary", size: 13 }),
      ui.text(name, { size: "xs", weight: "medium", color: isDim ? "muted" : "primary", lines: 1 }),
      ui.spacer(),
      ui.icon(statusToken(kind, style), { size: 13 }),
    ]);
  }
  const pushed = (state.mcpSessions || []).filter(function (s) { return s.active; }).map(function (s) {
    const info = brandForName(s.agent);
    return row(info.name, info.brand, s.done ? "ready" : s.needsInput ? "needs_input" : "working");
  });
  return pushed.concat((state.detected || []).map(function (d) {
    return row(d.agent, d.brand, d.working ? "working" : "ready");
  }));
}

function pushedRank(s) {
  return s.done ? 2 : s.needsInput ? 0 : 1;
}

/// One entry per agent, those needing you first, then running ones: what it pushed over MCP, its running sessions, and its account.
function mergedAgents(state) {
  const by = {};
  const order = [];
  function at(name, brand) {
    if (!by[name]) { by[name] = { name: name, brand: brand, sessions: [], mcp: null, acc: null }; order.push(name); }
    return by[name];
  }
  (state.mcpSessions || []).forEach(function (s) {
    if (!s.active) return;
    const info = brandForName(s.agent);
    const g = at(info.name, info.brand);
    if (!g.mcp || pushedRank(s) < pushedRank(g.mcp)) g.mcp = s;
  });
  (state.detected || []).forEach(function (d) { at(d.agent, d.brand).sessions.push(d); });
  mergedUsageAccounts(state).forEach(function (a) {
    at(a.agent, a.brand || a.id).acc = a;
  });
  function rank(g) {
    if (g.mcp && pushedRank(g.mcp) === 0) return 0;
    return g.mcp || g.sessions.length ? 1 : 2;
  }
  const all = order.map(function (k) { return by[k]; });
  return [0, 1, 2].reduce(function (sorted, r) {
    return sorted.concat(all.filter(function (g) { return rank(g) === r; }));
  }, []);
}

function agentDetail(state, g) {
  const parts = limitRows(g.acc);
  const age = limitsAge(g.acc);
  const expired = ((g.acc && g.acc.limits) || []).some(function (l) { return l.resetsAt && l.resetsAt <= Date.now(); });
  if (age || expired) {
    const footer = liveLimitsFooter(state, g.acc, age);
    if (footer) parts.push(footer);
  }
  if (parts.length === 0) {
    parts.push(g.acc ? liveLimitsFooter(state, g.acc, sessionCounts(g.acc))
      : ui.text("No usage data for this agent", { size: "xs", color: "muted", lines: 1 }));
  }
  if (g.sessions.length > 1) {
    parts.push(ui.vstack({ align: "leading", spacing: 4 }, g.sessions.map(function (d) {
      return ui.hstack({ align: "center", spacing: 6 }, [
        ui.text(d.workspace, { size: "xs", color: "muted", lines: 1 }),
        ui.spacer(),
        ui.text(d.working ? "Working" : "Idle", { size: "xs", color: "muted", lines: 1 }),
      ]);
    })));
  }
  return ui.vstack({ align: "leading", spacing: 10 }, parts);
}

function buildAgentRows(state) {
  const style = state.visualStyle || "Frosted Tiles";
  return mergedAgents(state).map(function (g) {
    const live = g.mcp && !g.mcp.done ? g.mcp : null;
    const running = g.sessions.length > 0 || Boolean(g.mcp);
    const kind = live ? (live.needsInput ? "needs_input" : "working")
      : g.sessions.some(function (d) { return d.working; }) ? "working" : "ready";
    const where = live ? live.message
      : g.sessions.length > 1 ? String(g.sessions.length) + " projects"
      : g.sessions.length === 1 ? g.sessions[0].workspace
      : g.mcp ? g.mcp.message : "";
    const isDim = !running || (kind === "ready" && style !== "Frosted Tiles");
    const status = running ? ui.icon(statusToken(kind, style), { size: 13 }) : ui.text("Not running", { size: "xs", color: "muted", lines: 1 });
    const tight = tightLimit(g.acc);
    return ui.hoverRow({
      spacing: 9,
      tapActionId: "toggle_expand",
      tapPayload: { id: g.name },
      content: [
        ui.icon(brandToken(g.brand), { color: isDim ? "muted" : "primary", size: 13 }),
        ui.text(g.name, { size: "xs", weight: "semibold", color: isDim ? "secondary" : "primary", lines: 1 }),
        ui.text(where, { size: "xs", color: "muted", lines: 1 }),
      ],
      trailing: tight ? ui.hstack({ align: "center", spacing: 8 }, [
        ui.text(tight.label + " " + Math.round(tight.percentUsed) + "%", { size: "xs", mono: true, color: tight.percentUsed >= 90 ? "red" : "amber", lines: 1 }),
        status,
      ]) : status,
      actions: g.acc ? [activityButtonFor(g.name)] : [],
      detail: state.expandedRowId === g.name ? agentDetail(state, g) : null,
    });
  });
}

function buildActivityDetail(state) {
  const name = state.inspectAgent;
  const acc = mergedUsageAccounts(state).find(function (u) { return u.agent === name; });
  const info = brandForName(name);
  const brand = (acc && acc.brand) || info.brand;
  const plan = (acc && acc.plan) || "Local";
  const age = limitsAge(acc).toLowerCase();
  const email = (acc && acc.email) || "Local account";
  const today = (acc && typeof acc.sessionsToday === "number") ? acc.sessionsToday : 0;
  const streak = (acc && typeof acc.streakDays === "number") ? acc.streakDays : 0;
  const month = (acc && typeof acc.sessionsLast30d === "number") ? acc.sessionsLast30d : 0;
  const counts = (acc && Array.isArray(acc.dailyCounts) && acc.dailyCounts.length > 0)
    ? acc.dailyCounts
    : new Array(182).fill(0);
  const labels = (acc && Array.isArray(acc.dailyLabels)) ? acc.dailyLabels : [];

  // "Local CLI" and friends are placeholders, nothing to copy.
  const copyButton = email.indexOf("@") === -1 ? [] : [
    ui.button({
      label: "",
      icon: state.copiedEmail ? "checkmark" : "doc.on.doc",
      style: "ghost",
      size: "xs",
      color: state.copiedEmail ? "green" : undefined,
      a11yLabel: state.copiedEmail ? "Copied" : "Copy account",
      actionId: "copy_email",
      payload: { email: email },
    }),
  ];
  const header = ui.hstack({ align: "center", spacing: 8 }, [
    ui.button({
      icon: "chevron.left",
      style: "icon_halo",
      a11yLabel: "Back to agents",
      actionId: "close_activity",
    }),
    ui.icon(brandToken(brand), { color: "primary", size: 16 }),
    ui.vstack({ align: "leading", spacing: 1 }, [
      ui.hstack({ align: "center", spacing: 5 }, [
        ui.text(name, { size: "sm", weight: "semibold", color: "primary", lines: 1 }),
        ui.text("· " + plan + (age ? " · " + age : ""), { size: "xs", color: "muted", lines: 1 }),
      ]),
      ui.hstack({ align: "center", spacing: 2 }, [
        ui.text(email, { size: "xs", color: "muted", lines: 1 }),
      ].concat(copyButton)),
    ]),
    ui.spacer(),
    ui.button({
      icon: state.refreshDoneUntil > 0 ? "checkmark" : "arrow.clockwise",
      style: "icon_halo",
      color: state.refreshDoneUntil > 0 ? "green" : undefined,
      active: Boolean(state.refreshing),
      a11yLabel: "Refresh usage",
      actionId: "refresh_usage",
    }),
  ]);

  const sections = [header];

  const limits = limitRows(acc);
  if (limits.length) sections.push(ui.vstack({ align: "leading", spacing: 10 }, limits));

  sections.push(
    ui.vstack({ align: "leading", spacing: 6 }, [
      ui.hstack({ align: "center", spacing: 6 }, [
        ui.text("Activity · Last 26 weeks", { size: "xs", weight: "semibold", color: "secondary" }),
        ui.spacer(),
        ui.text("Today " + String(today) + " · Streak " + String(streak) + "d · 30d " + String(month), { size: "xs", mono: true, color: "muted", lines: 1 }),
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

  return ui.vstack({ align: "leading", spacing: 9 }, sections);
}

definePlugin({
  initialState: {
    detected: [],
    mcpSessions: [],
    usageAccounts: [],
    mcpUsage: [],
    inspectAgent: null,
    expandedRowId: null,
    copiedEmail: false,
    copiedUntil: 0,
    refreshing: false,
    refreshStartedAt: 0,
    refreshDoneUntil: 0,
    liveLimits: false,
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
      liveLimits: prefs.liveLimits === true,
      visualStyle: prefs.visualStyle ? String(prefs.visualStyle) : "Frosted Tiles",
    });
  },

  onEvent(name, payload, ctx) {
    if (name === "hud:open") {
      // Opening the notch counts as seeing what finished. It leaves the list ten minutes later.
      const now = Date.now();
      const sessions = ctx.state.mcpSessions || [];
      if (!sessions.some(function (s) { return s.done; })) return;
      ctx.setState({
        mcpSessions: sessions.filter(function (s) {
          return !(s.done && s.seenAt && now - s.seenAt > 600000);
        }).map(function (s) {
          return s.done && !s.seenAt ? Object.assign({}, s, { seenAt: now }) : s;
        }),
      });
      return;
    }
    if (name === "usage" && Array.isArray(payload)) {
      alertLimits(payload, ctx);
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
      liveLimits: prefs.liveLimits === true,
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
        live: true,
        accentColor: "amber",
      };
    }
    const activeMcp = mcp.find(function (s) { return s.active && !s.done; })
      || mcp.find(function (s) { return s.active && s.done && !s.seenAt; });
    if (activeMcp) {
      const col = activeMcp.done ? "green" : "purple";
      return {
        left: ui.badge(activeMcp.agent, { color: col, pulse: !activeMcp.done }),
        right: ui.icon(activeMcp.done ? "status:check" : "status:orbit", { size: 13 }),
        priority: 90,
        live: !activeMcp.done,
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
      live: workingCount > 0,
      accentColor: workingCount > 0 ? "blue" : "green",
    };
  },

  renderCard(state) {
    const rows = buildCardRows(state);
    if (rows.length === 0) {
      return ui.hstack({ align: "center", spacing: 6 }, [
        ui.icon("sparkles", { color: "muted", size: 11 }),
        ui.text("No agents active", { size: "xs", color: "muted" }),
      ]);
    }
    return ui.vstack({ align: "leading", spacing: 7 }, rows);
  },

  renderExpanded(state) {
    if (state.inspectAgent) {
      return buildActivityDetail(state);
    }

    const rows = buildAgentRows(state);
    if (rows.length === 0) {
      return ui.hstack({ align: "center", spacing: 8 }, [
        ui.icon("sparkles", { color: "muted", size: 12 }),
        ui.text("No AI assistants found on this Mac", { size: "xs", color: "muted" }),
      ]);
    }
    return ui.vstack({ align: "leading", spacing: 4 }, rows);
  },

  onAction(actionId, payload, ctx) {
    if (actionId === "open_activity" && payload && payload.agent) {
      ctx.setState({ inspectAgent: String(payload.agent), copiedEmail: false });
    } else if (actionId === "close_activity") {
      ctx.setState({ inspectAgent: null, copiedEmail: false });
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
        liveLimits: prefs.liveLimits === true,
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
        percentUsed: typeof args.percentUsed === "number" ? Math.max(0, Math.min(100, args.percentUsed)) : null,
        usageDetail: args.detail ? String(args.detail) : "",
      };
      const prev = (ctx.state.mcpUsage || []).filter(function (u) { return u.agent !== info.name; });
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
