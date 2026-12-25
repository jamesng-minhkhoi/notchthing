var UNDO_MS = 6000;

function folderPref(ctx) {
  return String((ctx.preferences && ctx.preferences.folder) || "").trim();
}

/// Apple's own error text is unreadable, so only the case a person can fix is named.
function reason(res, folder, fallback) {
  return folder && /folder/i.test((res && res.error) || "") ? "No folder named \"" + folder + "\"." : fallback;
}

function syncNotes(ctx, showDoneBadge) {
  if (!ctx || !ctx.notes) return;
  var folder = folderPref(ctx);
  ctx.setState({ syncing: true, syncDoneUntil: 0 });
  ctx.notes.list({ folder: folder, limit: 6 }).then(function (res) {
    if (res && res.ok) {
      var gone = ctx.state.deletedIds || [];
      ctx.setState({
        notes: (Array.isArray(res.notes) ? res.notes : []).filter(function (n) { return gone.indexOf(n.id) === -1; }),
        needsPermission: false,
        syncing: false,
        syncDoneUntil: showDoneBadge ? Date.now() + 1400 : 0,
        syncError: "",
        lastSyncAt: Date.now()
      });
    } else {
      ctx.setState({
        needsPermission: Boolean(res && res.needsPermission),
        syncing: false,
        syncDoneUntil: 0,
        syncError: reason(res, folder, "Couldn't load your notes."),
        lastSyncAt: Date.now()
      });
    }
  });
}

/// The text stays in the box until Notes confirms it, so a failed save never loses it.
function createAppleNote(rawText, ctx) {
  var text = String(rawText || "").trim();
  if (!text || ctx.state.saveState === "saving") return false;
  var lines = text.split("\n");
  var title = lines[0].trim();
  var body = lines.slice(1).join("\n").trim();
  var folder = folderPref(ctx);

  ctx.setState({ saveState: "saving", savedUntil: 0, saveError: "" });
  ctx.notes.create({ title: title, body: body, folder: folder }).then(function (res) {
    var draft = ctx.state.draft || "";
    if (res && res.ok) {
      ctx.setState({
        draft: draft.trim() === text ? "" : draft,
        saveState: "saved",
        savedUntil: Date.now() + 1600
      });
      syncNotes(ctx, false);
    } else {
      ctx.setState({
        needsPermission: Boolean(res && res.needsPermission),
        // A dropped note joins whatever is being typed. Retry then saves what the box shows.
        draft: draft.indexOf(text) !== -1 ? draft : [draft, text].filter(Boolean).join(" "),
        saveState: "idle",
        savedUntil: 0,
        saveError: reason(res, folder, "Couldn't save.") + " Your note is still here."
      });
    }
  });
  return true;
}

/// Runs once the Undo time is over. Closing the app before then keeps the note.
function commitDelete(entry, ctx) {
  ctx.setState({
    pending: ctx.state.pending.filter(function (x) { return x.id !== entry.id; }),
    notes: ctx.state.notes.filter(function (n) { return n.id !== entry.id; }),
    deletedIds: ctx.state.deletedIds.concat(entry.id)
  });
  ctx.notes.delete(entry.id).then(function (res) {
    if (res && res.ok) return;
    ctx.setState({
      deletedIds: ctx.state.deletedIds.filter(function (x) { return x !== entry.id; }),
      deleteError: "Couldn't delete \"" + entry.title + "\"."
    });
    syncNotes(ctx, false);
  });
}

function errorRow(message, button) {
  return ui.hstack({ align: "center", spacing: 8 }, [
    ui.icon("exclamationmark.triangle.fill", { color: "amber", size: 12 }),
    ui.text(message, { size: "xs", color: "amber", lines: 1 }),
    ui.spacer(),
    button
  ]);
}

function focusNotes(ctx) {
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
    saveError: "",
    syncError: "",
    deleteError: "",
    pending: [],
    deletedIds: [],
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
    s.pending.forEach(function (entry) {
      if (now >= entry.until) commitDelete(entry, ctx);
    });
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
      right: ui.text("Notes", { size: "xs", mono: true, color: "secondary" }),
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
        ui.text(s.lastSyncAt ? "No notes yet" : "Loading notes…", { size: "xs", color: "muted" })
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
    var pendingIds = s.pending.map(function (x) { return x.id; });
    var items = (s.notes || []).filter(function (n, i) { return i < 4 || pendingIds.indexOf(n.id) !== -1; });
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

    if (s.saveError) {
      rows.push(errorRow(s.saveError, ui.button({ label: "Retry", style: "chip", a11yLabel: "Try saving again", actionId: "retry_save" })));
    }
    if (s.deleteError) {
      rows.push(errorRow(s.deleteError, ui.button({ label: "OK", style: "chip", actionId: "dismiss_delete_error" })));
    }
    if (s.syncError) {
      rows.push(errorRow(s.syncError, ui.button({ label: "Retry", style: "chip", a11yLabel: "Try loading again", actionId: "refresh_notes" })));
    }

    if (!items.length) {
      if (!s.lastSyncAt) rows.push(ui.text("Loading notes…", { size: "xs", color: "muted" }));
      else if (!s.syncError) rows.push(ui.text("No notes yet · Type above to create one.", { size: "xs", color: "muted" }));
      return ui.vstack({ align: "leading", spacing: 10 }, rows);
    }

    for (var i = 0; i < items.length; i++) {
      var n = items[i];
      var noteKey = n.id || String(i);
      if (pendingIds.indexOf(n.id) !== -1) {
        rows.push(ui.hoverRow({
          spacing: 10,
          content: [
            ui.icon("trash", { color: "muted", size: 24, tiled: true }),
            ui.text("\"" + (n.title || "Untitled") + "\" deleted", { size: "xs", color: "muted", lines: 1 })
          ],
          trailing: ui.button({ label: "Undo", style: "chip", a11yLabel: "Undo delete", actionId: "undo_delete", payload: { id: n.id } }),
          actions: [ui.button({ label: "Undo", style: "chip", a11yLabel: "Undo delete", actionId: "undo_delete", payload: { id: n.id } })]
        }));
        continue;
      }
      var isCopied = Boolean(s.copiedId && s.copiedId === noteKey);
      rows.push(
        ui.hoverRow({
          spacing: 10,
          tapActionId: "open_note",
          tapPayload: { id: n.id },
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
              icon: isCopied ? "checkmark" : "doc.on.doc",
              style: "icon_halo",
              color: isCopied ? "green" : undefined,
              active: Boolean(isCopied),
              a11yLabel: "Copy note",
              actionId: "copy_note",
              payload: { index: i }
            }),
            ui.button({
              icon: "trash",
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
      ctx.setState(p.value.trim() ? { draft: p.value } : { draft: p.value, saveError: "" });
      return;
    }
    if (id === "add_note") {
      createAppleNote((p && p.value) || ctx.state.draft || "", ctx);
      return;
    }
    if (id === "retry_save") {
      createAppleNote(ctx.state.draft, ctx);
      return;
    }
    if (id === "dismiss_delete_error") {
      ctx.setState({ deleteError: "" });
      return;
    }
    if (id === "undo_delete" && p && p.id) {
      ctx.setState({ pending: ctx.state.pending.filter(function (x) { return x.id !== p.id; }) });
      return;
    }
    if (id === "refresh_notes" || id === "preferences_changed") {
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
        // Older app versions don't send the full text.
        var text = target.text || (target.snippet ? target.title + "\n" + target.snippet : target.title);
        ctx.clipboard.writeText(text);
        ctx.setState({ copiedId: target.id || String(p.index), copiedUntil: Date.now() + 1200 });
      }
      return;
    }
    if (id === "delete_note" && p && p.id) {
      var doomed = ctx.state.notes.find(function (n) { return n.id === p.id; });
      if (doomed && !ctx.state.pending.some(function (x) { return x.id === p.id; })) {
        ctx.setState({
          pending: ctx.state.pending.concat({ id: p.id, title: doomed.title || "Untitled", until: Date.now() + UNDO_MS }),
          deleteError: ""
        });
      }
    }
  },

  onDrop: function (p, ctx) {
    if (p && p.kind === "drop:text" && p.value) {
      // Busy saving another note: keep the text where it can be seen instead of dropping it.
      if (!createAppleNote(p.value, ctx)) {
        ctx.setState({ draft: [ctx.state.draft, p.value].filter(Boolean).join(" ") });
      }
    }
  }
});
