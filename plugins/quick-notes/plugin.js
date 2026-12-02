function syncNotes(ctx) {
  if (!ctx || !ctx.notes) return;
  var folder = String((ctx.preferences && ctx.preferences.folder) || "").trim();
  ctx.setState({ syncing: true });
  ctx.notes.list({ folder: folder, limit: 6 }).then(function (res) {
    if (res && res.ok) {
      ctx.setState({
        notes: Array.isArray(res.notes) ? res.notes : [],
        needsPermission: false,
        syncing: false,
        error: "",
        lastSyncAt: Date.now()
      });
    } else {
      ctx.setState({
        needsPermission: Boolean(res && res.needsPermission),
        syncing: false,
        error: (res && res.error) || "",
        lastSyncAt: Date.now()
      });
    }
  });
}

function createAppleNote(rawText, ctx) {
  var text = String(rawText || "").trim();
  if (!text) return;
  var lines = text.split("\n");
  var title = lines[0].trim();
  var body = lines.slice(1).join("\n").trim();
  var folder = String((ctx.preferences && ctx.preferences.folder) || "").trim();

  ctx.setState({ draft: "", statusText: "Saving to Apple Notes...", statusIsError: false });
  ctx.notes.create({ title: title, body: body, folder: folder }).then(function (res) {
    if (res && res.ok) {
      ctx.setState({ statusText: "Saved to Apple Notes", statusIsError: false });
      syncNotes(ctx);
    } else {
      ctx.setState({
        needsPermission: Boolean(res && res.needsPermission),
        statusText: (res && res.error) || "Could not save note",
        statusIsError: true
      });
    }
  });
}

definePlugin({
  initialState: {
    draft: "",
    notes: [],
    needsPermission: false,
    syncing: false,
    statusText: "",
    error: "",
    lastSyncAt: 0
  },

  onMount: function (ctx) {
    syncNotes(ctx);
  },

  onEvent: function (name, _payload, ctx) {
    if (name === "hud:open" && Date.now() - (ctx.state.lastSyncAt || 0) > 10000) {
      syncNotes(ctx);
    }
  },

  renderCollapsed: function (s) {
    var hs = s.notes || [];
    if (!hs.length) return null;
    return {
      left: ui.icon("note.text", { color: "amber", size: 11 }),
      right: ui.text(hs.length + " notes", { size: "xs", mono: true, color: "secondary" }),
      priority: 35,
      accentColor: "amber"
    };
  },

  renderCard: function (s) {
    var items = (s.notes || []).slice(0, 3);
    if (s.needsPermission) {
      return ui.vstack({ align: "leading", spacing: 6 }, [
        ui.text("Apple Notes", { size: "xs", weight: "semibold", color: "amber" }),
        ui.text("Grant Automation access to sync Notes.app", { size: "xs", color: "muted", lines: 2 }),
        ui.button({ label: "Connect", style: "primary", actionId: "refresh_notes" })
      ]);
    }
    if (!items.length) {
      return ui.vstack({ align: "leading", spacing: 4 }, [
        ui.text("Apple Notes", { size: "xs", weight: "semibold", color: "amber" }),
        ui.text("No notes yet", { size: "xs", color: "muted" })
      ]);
    }
    return ui.vstack(
      { align: "leading", spacing: 6 },
      [ui.text("Apple Notes", { size: "xs", weight: "semibold", color: "amber" })].concat(
        items.map(function (n) {
          return ui.hstack({ align: "center", spacing: 6 }, [
            ui.icon("circle.fill", { color: "amber", size: 5 }),
            ui.text(n.title || "Untitled", { size: "xs", color: "primary", lines: 1 }),
            ui.spacer(),
            ui.text(n.timeLabel || "", { size: "xs", mono: true, color: "muted" })
          ]);
        })
      )
    );
  },

  renderExpanded: function (s, ctx) {
    var prefs = (ctx && ctx.preferences) || {};
    var ph = prefs.placeholder || "New Apple Note...";
    var folderLabel = prefs.folder ? "Apple Notes · " + prefs.folder : "Apple Notes · All Notes";
    var items = (s.notes || []).slice(0, 4);

    var inputRow = ui.hstack({ align: "center", spacing: 8 }, [
      ui.input({
        placeholder: ph,
        value: s.draft || "",
        actionId: "draft_change",
        submitActionId: "add_note"
      }),
      ui.button({
        label: "Add",
        style: "primary",
        disabled: !(s.draft || "").trim(),
        actionId: "add_note"
      })
    ]);

    var subBar = ui.hstack({ align: "center", spacing: 6 }, [
      ui.icon("note.text", { color: "amber", size: 11 }),
      ui.text(s.statusText || folderLabel, {
        size: "xs",
        color: s.statusText ? (s.statusIsError ? "amber" : "green") : "muted",
        lines: 1
      }),
      ui.spacer(),
      ui.button({
        icon: "arrow.clockwise",
        style: "icon_halo",
        active: Boolean(s.syncing),
        a11yLabel: "Sync with Apple Notes",
        actionId: "refresh_notes"
      })
    ]);

    var rows = [inputRow, subBar];

    if (s.needsPermission) {
      rows.push(
        ui.hstack({ align: "center", spacing: 10 }, [
          ui.icon("lock.shield", { color: "amber", size: 24, tiled: true }),
          ui.vstack({ align: "leading", spacing: 1 }, [
            ui.text("Connect to Apple Notes", { size: "xs", weight: "semibold", color: "primary" }),
            ui.text("Allow Automation access to sync with Notes.app", { size: "xs", color: "muted", lines: 1 })
          ]),
          ui.spacer(),
          ui.button({ label: "Connect", style: "primary", actionId: "refresh_notes" })
        ])
      );
      return ui.vstack({ align: "leading", spacing: 10 }, rows);
    }

    if (!items.length) {
      rows.push(ui.text("No notes in Apple Notes yet · Type above to create one.", { size: "xs", color: "muted" }));
      return ui.vstack({ align: "leading", spacing: 10 }, rows);
    }

    for (var i = 0; i < items.length; i++) {
      var n = items[i];
      rows.push(
        ui.hstack({ align: "center", spacing: 8 }, [
          ui.icon("note.text", { color: "amber", size: 24, tiled: true }),
          ui.vstack({ align: "leading", spacing: 1 }, [
            ui.text(n.title || "Untitled", { size: "xs", weight: "medium", color: "primary", lines: 1 }),
            n.snippet
              ? ui.text(n.snippet, { size: "xs", color: "muted", lines: 1 })
              : ui.text(n.folder || "Notes", { size: "xs", color: "muted", lines: 1 })
          ]),
          ui.spacer(),
          n.timeLabel ? ui.text(n.timeLabel, { size: "xs", mono: true, color: "muted" }) : ui.spacer(0),
          ui.button({
            icon: "arrow.up.forward.app",
            style: "icon_halo",
            a11yLabel: "Open in Apple Notes",
            actionId: "open_note",
            payload: { id: n.id }
          }),
          ui.button({
            icon: "doc.on.doc",
            style: "icon_halo",
            a11yLabel: "Copy note",
            actionId: "copy_note",
            payload: { index: i }
          }),
          ui.button({
            icon: "xmark",
            style: "icon_halo",
            a11yLabel: "Delete note from Apple Notes",
            actionId: "delete_note",
            payload: { id: n.id }
          })
        ])
      );
    }

    return ui.vstack({ align: "leading", spacing: 8 }, rows);
  },

  onAction: function (id, p, ctx) {
    if (id === "draft_change" && p && typeof p.value === "string") {
      ctx.setState({ draft: p.value, statusText: "", statusIsError: false });
      return;
    }
    if (id === "add_note") {
      createAppleNote((p && p.value) || ctx.state.draft || "", ctx);
      return;
    }
    if (id === "refresh_notes" || id === "preferences_changed") {
      ctx.setState({ statusText: "", statusIsError: false });
      syncNotes(ctx);
      return;
    }
    if (id === "open_note" && p && p.id) {
      ctx.notes.open(p.id);
      return;
    }
    if (id === "copy_note" && p && typeof p.index === "number") {
      var target = (ctx.state.notes || [])[p.index];
      if (target) {
        var text = target.snippet ? target.title + "\n" + target.snippet : target.title;
        ctx.clipboard.writeText(text);
        ctx.setState({ statusText: "Copied to clipboard" });
      }
      return;
    }
    if (id === "delete_note" && p && p.id) {
      ctx.notes.delete(p.id).then(function (res) {
        if (res && res.ok) {
          ctx.setState({ statusText: "Deleted from Apple Notes" });
          syncNotes(ctx);
        }
      });
    }
  },

  onDrop: function (p, ctx) {
    if (p && p.kind === "drop:text" && p.value) {
      createAppleNote(p.value, ctx);
    }
  }
});
