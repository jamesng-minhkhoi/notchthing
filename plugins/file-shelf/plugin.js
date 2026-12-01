definePlugin({
  initialState: {
    files: [],
  },

  renderCollapsed(state) {
    if (!state.files || state.files.length === 0) return null;
    return {
      left: ui.icon("tray.full.fill", { color: "blue", size: 12 }),
      right: ui.text(state.files.length + " files", { size: "xs", mono: true, color: "blue" }),
      priority: 50,
    };
  },

  renderCard(state) {
    return ui.fileTiles(state.files || [], {
      removeActionId: "remove_file",
      clearActionId: "clear_all",
      emptyTitle: "Drop files here",
      emptySubtitle: "Drag out anywhere",
    });
  },

  renderExpanded(state) {
    return ui.fileTiles(state.files || [], {
      removeActionId: "remove_file",
      clearActionId: "clear_all",
      emptyTitle: "Drop files here",
      emptySubtitle: "Drag out anywhere",
    });
  },

  onDrop(payload, ctx) {
    const name = payload.fileName || payload.value.split("/").pop() || "Untitled";
    const next = [{ name: name, path: payload.value }].concat(ctx.state.files || []);
    ctx.setState({ files: next.slice(0, 12) });
  },

  onAction(actionId, payload, ctx) {
    if (actionId === "clear_all") {
      ctx.setState({ files: [] });
    } else if (actionId === "remove_file" && payload && typeof payload.index === "number") {
      const copy = (ctx.state.files || []).slice();
      copy.splice(payload.index, 1);
      ctx.setState({ files: copy });
    }
  },
});
