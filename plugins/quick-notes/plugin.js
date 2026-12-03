function syncNotes(ctx, showDoneBadge) {
  if (!ctx || !ctx.notes) return;
  var folder = String((ctx.preferences && ctx.preferences.folder) || "").trim();
  ctx.setState({ syncing: true, syncDoneUntil: 0 });
  ctx.notes.list({ folder: folder, limit: 6 }).then(function (res) {
    if (res && res.ok) {
      ctx.setState({
        notes: Array.isArray(res.notes) ? res.notes : [],
        needsPermission: false,
        syncing: false,
        syncDoneUntil: showDoneBadge ? Date.now() + 1400 : 0,
        error: "",
        lastSyncAt: Date.now()
      });
    } else {
      ctx.setState({
        needsPermission: Boolean(res && res.needsPermission),
        syncing: false,
        syncDoneUntil: 0,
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

  ctx.setState({ draft: "", saveState: "saving", savedUntil: 0, error: "" });
  ctx.notes.create({ title: title, body: body, folder: folder }).then(function (res) {
    if (res && res.ok) {
      ctx.setState({ saveState: "saved", savedUntil: Date.now() + 1600, error: "" });
      syncNotes(ctx, false);
    } else {
      ctx.setState({
        needsPermission: Boolean(res && res.needsPermission),
        saveState: "idle",
        savedUntil: 0,
        error: (res && res.error) || "Could not save note"
      });
    }
  });
}

function focusNotes(ctx) {
  ctx.setState({ error: "", saveState: "idle", savedUntil: 0 });
  if (!(ctx.state && ctx.state.notes && ctx.state.notes.length)) {
    syncNotes(ctx, false);
  }
}

definePlugin({
  initialState: {
    draft: "",
    notes: [],
    needsPermission: false,
    syncing: false,
    syncDoneUntil: 0,
    saveState: "idle",
    savedUntil: 0,
    copiedId: "",
    copiedUntil: 0,
    error: "",
    lastSyncAt: 0
  },

  onMount: function (ctx) {
    syncNotes(ctx, false);
  },

  onTick: function (ctx) {
    var s = ctx && ctx.state;
    if (!s) return;
    var now = Date.now();
    var patch = null;
    if (s.savedUntil > 0 && now >= s.savedUntil) {
      patch = patch || {};
      patch.saveState = "idle";
      patch.savedUntil = 0;
    }
    if (s.syncDoneUntil > 0 && now >= s.syncDoneUntil) {
      patch = patch || {};
      patch.syncDoneUntil = 0;
    }
    if (s.copiedUntil > 0 && now >= s.copiedUntil) {
      patch = patch || {};
      patch.copiedId = "";
      patch.copiedUntil = 0;
    }
    if (patch) ctx.setState(patch);
  },

  onEvent: function (name, _payload, ctx) {
    if (name === "command:focus_notes") {
      focusNotes(ctx);
      return;
    }
    if (name === "hud:open" && Date.now() - (ctx.state.lastSyncAt || 0) > 10000) {
      syncNotes(ctx, false);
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
    var items = (s.notes || []).slice(0, 4);
    if (s.needsPermission) {
      return ui.vstack({ align: "leading", spacing: 6 }, [
        ui.text("Grant Automation access to sync Notes", { size: "xs", color: "muted", lines: 2 }),
        ui.button({ label: "Connect", style: "primary", actionId: "refresh_notes" })
      ]);
    }
    if (!items.length) {
      return ui.vstack({ align: "leading", spacing: 4 }, [
        ui.text("No notes yet", { size: "xs", color: "muted" })
      ]);
    }
    return ui.vstack(
      { align: "leading", spacing: 7 },
      items.map(function (n) {
        return ui.hstack({ align: "center", spacing: 6 }, [
          ui.icon("circle.fill", { color: "amber", size: 5 }),
          ui.text(n.title || "Untitled", { size: "xs", color: "primary", lines: 1 }),
          ui.spacer(),
          ui.text(n.timeLabel || "", { size: "xs", mono: true, color: "muted" })
        ]);
      })
    );
  },

  renderExpanded: function (s, ctx) {
    var prefs = (ctx && ctx.preferences) || {};
    var ph = prefs.placeholder || "New note...";
    var items = (s.notes || []).slice(0, 4);
    var isSaving = s.saveState === "saving";
    var isSaved = s.saveState === "saved";
    var isSyncDone = !s.syncing && (s.syncDoneUntil || 0) > 0;

    var addButton;
    if (isSaving) {
      addButton = ui.button({
        label: "Saving",
        icon: "ellipsis",
        style: "primary",
        color: "amber",
        disabled: true,
        actionId: "add_note"
      });
    } else if (isSaved) {
      addButton = ui.button({
        label: "Saved",
        icon: "checkmark",
        style: "primary",
        color: "green",
        actionId: "add_note"
      });
    } else {
      addButton = ui.button({
        label: "Add",
        style: "primary",
        disabled: !(s.draft || "").trim(),
        actionId: "add_note"
      });
    }

    var syncButton = ui.button({
      icon: isSyncDone ? "checkmark" : "arrow.clockwise",
      style: "icon_halo",
      color: isSyncDone ? "green" : (s.syncing ? "amber" : undefined),
      active: Boolean(s.syncing || isSyncDone),
      a11yLabel: "Sync notes",
      actionId: "refresh_notes"
    });

    var inputRow = ui.hstack({ align: "center", spacing: 8 }, [
      ui.input({
        placeholder: ph,
        value: s.draft || "",
        actionId: "draft_change",
        submitActionId: "add_note"
      }),
      addButton,
      syncButton
    ]);

    var rows = [inputRow];

    if (s.needsPermission) {
      rows.push(
        ui.hstack({ align: "center", spacing: 10 }, [
          ui.icon("lock.shield", { color: "amber", size: 24, tiled: true }),
          ui.vstack({ align: "leading", spacing: 1 }, [
            ui.text("Automation access required", { size: "xs", weight: "semibold", color: "primary" }),
            ui.text("Allow access to sync your notes", { size: "xs", color: "muted", lines: 1 })
          ]),
          ui.spacer(),
          ui.button({ label: "Connect", style: "primary", actionId: "refresh_notes" })
        ])
      );
      return ui.vstack({ align: "leading", spacing: 10 }, rows);
    }

    if (s.error) {
      rows.push(
        ui.hstack({ align: "center", spacing: 8 }, [
          ui.icon("exclamationmark.triangle.fill", { color: "amber", size: 12 }),
          ui.text(s.error, { size: "xs", color: "amber", lines: 1 }),
          ui.spacer(),
          ui.button({ label: "Retry", style: "chip", actionId: "refresh_notes" })
        ])
      );
    }

    if (!items.length) {
      rows.push(ui.text("No notes yet · Type above to create one.", { size: "xs", color: "muted" }));
      return ui.vstack({ align: "leading", spacing: 10 }, rows);
    }

    for (var i = 0; i < items.length; i++) {
      var n = items[i];
      var noteKey = n.id || String(i);
      var isCopied = Boolean(s.copiedId && s.copiedId === noteKey);
      rows.push(
        ui.hoverRow({
          spacing: 10,
          content: [
            ui.icon("note.text", { color: "amber", size: 24, tiled: true }),
            ui.vstack({ align: "leading", spacing: 1 }, [
              ui.text(n.title || "Untitled", { size: "xs", weight: "medium", color: "primary", lines: 1 }),
              n.snippet
                ? ui.text(n.snippet, { size: "xs", color: "muted", lines: 1 })
                : ui.text(n.folder || "Notes", { size: "xs", color: "muted", lines: 1 })
            ])
          ],
          trailing: n.timeLabel ? ui.text(n.timeLabel, { size: "xs", mono: true, color: "muted" }) : null,
          actions: [
            ui.button({
              icon: "arrow.up.forward.app",
              style: "icon_halo",
              a11yLabel: "Open note",
              actionId: "open_note",
              payload: { id: n.id }
            }),
            ui.button({
              icon: isCopied ? "checkmark" : "doc.on.doc",
              style: "icon_halo",
              color: isCopied ? "green" : undefined,
              active: Boolean(isCopied),
              a11yLabel: "Copy note",
              actionId: "copy_note",
              payload: { index: i }
            }),
            ui.button({
              icon: "xmark",
              style: "icon_halo",
              a11yLabel: "Delete note",
              actionId: "delete_note",
              payload: { id: n.id }
            })
          ]
        })
      );
    }

    return ui.vstack({ align: "leading", spacing: 4 }, rows);
  },

  onAction: function (id, p, ctx) {
    if (id === "command:focus_notes") {
      focusNotes(ctx);
      return;
    }
    if (id === "draft_change" && p && typeof p.value === "string") {
      ctx.setState({ draft: p.value, error: "" });
      return;
    }
    if (id === "add_note") {
      createAppleNote((p && p.value) || ctx.state.draft || "", ctx);
      return;
    }
    if (id === "refresh_notes" || id === "preferences_changed") {
      ctx.setState({ error: "" });
      syncNotes(ctx, true);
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
        ctx.setState({ copiedId: target.id || String(p.index), copiedUntil: Date.now() + 1200 });
      }
      return;
    }
    if (id === "delete_note" && p && p.id) {
      var remaining = (ctx.state.notes || []).filter(function (item) {
        return item.id !== p.id;
      });
      ctx.setState({ notes: remaining });
      ctx.notes.delete(p.id).then(function (res) {
        if (!res || !res.ok) {
          syncNotes(ctx, false);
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
