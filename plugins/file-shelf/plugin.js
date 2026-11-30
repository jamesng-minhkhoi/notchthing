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

  renderExpanded(state) {
    const items = (state.files || []).slice(0, 3).map(function (file, idx) {
      return ui.hstack({ align: "center", spacing: 8 }, [
        ui.icon("doc.fill", { color: "blue", size: 12 }),
        ui.text(file.name, { size: "xs", color: "primary", lines: 1 }),
        ui.spacer(),
        ui.button({
          label: "Remove",
          style: "ghost",
          actionId: "remove_file",
          payload: { index: idx },
        }),
      ]);
    });

    if (items.length === 0) {
      return ui.dropzone("Drop any file or image here to stash", ["drop:file", "drop:image"]);
    }

    return ui.vstack({ align: "leading", spacing: 6 }, [
      ...items,
      ui.hstack({ align: "center", spacing: 8 }, [
        ui.text(state.files.length + " stashed locally", { size: "xs", color: "muted" }),
        ui.spacer(),
        ui.button({ label: "Clear All", style: "subtle", actionId: "clear_all" }),
      ]),
    ]);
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
