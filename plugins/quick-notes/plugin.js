definePlugin({
  initialState: {
    draft: "",
    notes: [],
    copied: false,
  },

  onMount(ctx) {
    const saved = ctx.storage.get("notes");
    if (Array.isArray(saved)) {
      ctx.setState({ notes: saved });
    }
  },

  renderCollapsed(state) {
    if (!state.notes || state.notes.length === 0) return null;
    return {
      left: ui.icon("note.text", { color: "amber", size: 11 }),
      right: ui.text(String(state.notes.length) + " notes", { size: "xs", mono: true, color: "secondary" }),
      priority: 35,
    };
  },

  renderExpanded(state) {
    const items = (state.notes || []).slice(0, 3);
    return ui.vstack({ spacing: 8 }, [
      ui.hstack({ align: "center", spacing: 6 }, [
        ui.input({
          placeholder: "Jot down a quick note...",
          value: state.draft || "",
          actionId: "draft_change",
          submitActionId: "add_note",
        }),
        ui.button({ label: "Save", style: "primary", actionId: "add_note" }),
      ]),
      items.length === 0
        ? ui.text("Your notes persist automatically across restarts.", { size: "xs", color: "muted" })
        : ui.vstack(
            { spacing: 4 },
            items.map(function (note, idx) {
              return ui.hstack({ align: "center", spacing: 6 }, [
                ui.text(note, { size: "xs", color: "primary", lines: 1 }),
                ui.spacer(),
                ui.button({
                  label: "Copy",
                  style: "ghost",
                  actionId: "copy_note",
                  payload: { index: idx },
                }),
                ui.button({
                  label: "×",
                  style: "ghost",
                  actionId: "delete_note",
                  payload: { index: idx },
                }),
              ]);
            })
          ),
    ]);
  },

  onAction(actionId, payload, ctx) {
    if (actionId === "draft_change" && payload && typeof payload.value === "string") {
      ctx.setState({ draft: payload.value });
      return;
    }
    if (actionId === "add_note") {
      const text = String((payload && payload.value) || ctx.state.draft || "").trim();
      if (!text) return;
      const next = [text].concat(ctx.state.notes || []).slice(0, 12);
      ctx.storage.set("notes", next);
      ctx.setState({ notes: next, draft: "", copied: false });
      return;
    }
    if (actionId === "copy_note" && payload && typeof payload.index === "number") {
      const target = (ctx.state.notes || [])[payload.index];
      if (target) {
        ctx.clipboard.writeText(target);
        ctx.setState({ copied: true });
      }
      return;
    }
    if (actionId === "delete_note" && payload && typeof payload.index === "number") {
      const next = (ctx.state.notes || []).filter(function (_, i) {
        return i !== payload.index;
      });
      ctx.storage.set("notes", next);
      ctx.setState({ notes: next });
    }
  },

  onDrop(payload, ctx) {
    if (payload && payload.kind === "drop:text" && payload.value) {
      const text = String(payload.value).trim();
      if (!text) return;
      const next = [text].concat(ctx.state.notes || []).slice(0, 12);
      ctx.storage.set("notes", next);
      ctx.setState({ notes: next });
    }
  },
});
