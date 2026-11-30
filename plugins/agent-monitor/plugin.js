definePlugin({
  initialState: {
    active: false,
    agent: "Claude Code",
    message: "Idle — waiting for Local MCP updates",
    progress: 0,
    done: false,
  },

  renderCollapsed(state) {
    if (!state.active) return null;
    const pct = Math.round(state.progress * 100) + "%";
    return {
      left: ui.badge(state.agent, {
        color: state.done ? "green" : "purple",
        pulse: !state.done,
      }),
      right: ui.text(state.done ? "Done" : pct, {
        size: "xs",
        mono: true,
        color: state.done ? "green" : "purple",
      }),
      priority: 90,
    };
  },

  renderExpanded(state) {
    const pctText = state.done ? "Done" : Math.round(state.progress * 100) + "%";
    return ui.vstack({ align: "leading", spacing: 10 }, [
      ui.hstack({ align: "center", spacing: 8 }, [
        ui.badge(state.agent, {
          color: state.done ? "green" : "purple",
          pulse: state.active && !state.done,
        }),
        ui.vstack({ align: "leading", spacing: 2 }, [
          ui.text(state.message, { size: "sm", weight: "medium", color: "primary" }),
          ui.text("Local MCP · 127.0.0.1:41920", { size: "xs", color: "muted", mono: true }),
        ]),
        ui.spacer(),
        ui.text(pctText, {
          size: "xs",
          mono: true,
          color: state.done ? "green" : "purple",
        }),
      ]),
      ui.progress(state.progress, { color: state.done ? "green" : "purple" }),
      ui.hstack({ align: "center", spacing: 8 }, [
        ui.spacer(),
        ui.button({ label: "Clear", style: "subtle", actionId: "clear" }),
      ]),
    ]);
  },

  onAction(actionId, _payload, ctx) {
    if (actionId === "clear") {
      ctx.setState({
        active: false,
        progress: 0,
        done: false,
        message: "Idle — waiting for Local MCP updates",
      });
    }
  },

  onMCP(toolName, args, ctx) {
    if (toolName === "update_status") {
      const progress = typeof args.progress === "number" ? Math.max(0, Math.min(1, args.progress)) : 0.5;
      const done = Boolean(args.done) || progress >= 1;
      const agent = args.agent ? String(args.agent) : ctx.state.agent;
      const message = String(args.message || "Working...");
      ctx.setState({ active: true, agent, message, progress, done });
      if (done) {
        ctx.notify(agent + " Finished", message);
      }
      return { ok: true, done, progress };
    }
    return { ok: false, error: "Unknown tool: " + toolName };
  },
});
