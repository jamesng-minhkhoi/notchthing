function classifyClip(raw) {
  var t = String(raw || "").trim();
  if (/^https?:\/\//i.test(t)) return { kind: "url", sub: "URL" };
  if (/^#[0-9a-f]{3,8}$/i.test(t)) return { kind: "color", sub: "Color" };
  return { kind: "text", sub: "Text" };
}

function addClip(ctx, rawText) {
  var text = String(rawText || "").trim();
  if (!text) return;
  var clips = (ctx.state.clips || []).slice();
  if (clips.length && clips[0].text === text) return;
  clips = clips.filter(function (c) { return c.text !== text; });
  var info = classifyClip(text);
  clips.unshift({
    id: "c-" + Date.now(),
    kind: info.kind,
    sub: info.sub,
    text: text,
    pinned: false
  });
  var pinned = clips.filter(function (c) { return c.pinned; });
  var unpinned = clips.filter(function (c) { return !c.pinned; }).slice(0, Math.max(0, 15 - pinned.length));
  var next = pinned.concat(unpinned);
  ctx.storage.set("clips", next);
  ctx.setState({ clips: next });
}

function iconForClip(c) {
  if (c.kind === "url") return "link";
  if (c.kind === "color") return "paintpalette";
  return "text.alignleft";
}

definePlugin({
  initialState: {
    tab: "shelf",
    files: [],
    clips: [],
    copiedId: ""
  },

  onMount: function (ctx) {
    var savedClips = ctx.storage.get("clips");
    if (Array.isArray(savedClips)) {
      ctx.setState({ clips: savedClips });
    }
  },

  renderCollapsed: function (s) {
    var fLen = (s.files || []).length;
    var cLen = (s.clips || []).length;
    if (fLen === 0 && cLen === 0) return null;
    var label = cLen === 0 ? fLen + " files" : (fLen + cLen) + " items";
    return {
      left: ui.icon("tray.and.arrow.down.fill", { color: "blue", size: 12 }),
      right: ui.text(label, { size: "xs", mono: true, color: "blue" }),
      priority: 50,
      accentColor: "blue"
    };
  },

  renderCard: function (s) {
    var files = s.files || [];
    var clips = s.clips || [];
    if (!files.length && !clips.length) {
      return ui.fileTiles([], {
        removeActionId: "remove_file",
        clearActionId: "clear_all",
        emptyTitle: "Drop files here",
        emptySubtitle: "Drag out anywhere"
      });
    }
    var rows = [];
    if (files.length) {
      rows.push(
        ui.hstack({ align: "center", spacing: 6 }, files.slice(0, 2).map(function (f) {
          return ui.hstack({ align: "center", spacing: 4 }, [
            ui.icon("doc.fill", { color: "blue", size: 11 }),
            ui.text(f.name, { size: "xs", color: "primary", lines: 1 })
          ]);
        }))
      );
    }
    if (clips.length) {
      rows.push(ui.text(clips[0].text, { size: "xs", color: "muted", lines: 2 }));
    }
    return ui.vstack({ align: "leading", spacing: 8 }, rows);
  },

  renderExpanded: function (s) {
    var files = s.files || [];
    var clips = s.clips || [];
    var tab = s.tab || "shelf";

    var header = ui.hstack({ align: "center", spacing: 8 }, [
      ui.segmented([
        { label: "Shelf · " + files.length, actionId: "tab_shelf", active: tab === "shelf" },
        { label: "Clipboard · " + clips.length, actionId: "tab_clips", active: tab === "clips" }
      ]),
      ui.spacer(),
      ui.button({ label: "Clear", style: "ghost", actionId: "clear_all" })
    ]);

    if (tab === "shelf") {
      return ui.vstack({ align: "leading", spacing: 10 }, [
        header,
        ui.fileTiles(files, {
          removeActionId: "remove_file",
          clearActionId: "clear_all",
          emptyTitle: "Drop files here",
          emptySubtitle: "Drag out anywhere"
        })
      ]);
    }

    if (!clips.length) {
      return ui.vstack({ align: "leading", spacing: 10 }, [
        header,
        ui.text("Copy any text, link, or color (⌘C) to capture it here.", { size: "xs", color: "muted" })
      ]);
    }

    var clipRows = clips.slice(0, 5).map(function (c, i) {
      var isCopied = s.copiedId === c.id;
      return ui.hstack({ align: "center", spacing: 8 }, [
        ui.icon(iconForClip(c), { color: c.kind === "color" ? "green" : "secondary", size: 22, tiled: true }),
        ui.vstack({ align: "leading", spacing: 1 }, [
          ui.text(c.text, { size: "xs", weight: "medium", color: "primary", lines: 1 }),
          ui.text(isCopied ? "Copied" : c.sub, { size: "xs", color: isCopied ? "green" : "muted", lines: 1 })
        ]),
        ui.spacer(),
        ui.button({
          icon: "doc.on.doc",
          style: "icon_halo",
          a11yLabel: "Copy to clipboard",
          actionId: "copy_clip",
          payload: { index: i }
        }),
        ui.button({
          icon: c.pinned ? "pin.fill" : "pin",
          style: "icon_halo",
          active: Boolean(c.pinned),
          a11yLabel: c.pinned ? "Unpin clip" : "Pin clip",
          actionId: "pin_clip",
          payload: { index: i }
        }),
        ui.button({
          icon: "xmark",
          style: "icon_halo",
          a11yLabel: "Remove clip",
          actionId: "remove_clip",
          payload: { index: i }
        })
      ]);
    });

    return ui.vstack({ align: "leading", spacing: 8 }, [header].concat(clipRows));
  },

  onEvent: function (name, payload, ctx) {
    if (name === "clipboard:change" && payload && payload.text) {
      addClip(ctx, payload.text);
    }
  },

  onDrop: function (p, ctx) {
    if (p && p.kind === "drop:text" && p.value) {
      addClip(ctx, p.value);
      ctx.setState({ tab: "clips" });
      return;
    }
    var n = (p && p.fileName) || (p && p.value ? p.value.split("/").pop() : "Untitled") || "Untitled";
    var next = [{ name: n, path: p.value }].concat(ctx.state.files || []).slice(0, 12);
    ctx.setState({ files: next, tab: "shelf" });
  },

  onAction: function (id, p, ctx) {
    if (id === "tab_shelf") { ctx.setState({ tab: "shelf" }); return; }
    if (id === "tab_clips") { ctx.setState({ tab: "clips" }); return; }
    if (id === "clear_all") {
      var pinned = (ctx.state.clips || []).filter(function (c) { return c.pinned; });
      ctx.storage.set("clips", pinned);
      ctx.setState({ files: [], clips: pinned, copiedId: "" });
      return;
    }
    if (id === "remove_file" && p && typeof p.index === "number") {
      var fs = (ctx.state.files || []).slice();
      fs.splice(p.index, 1);
      ctx.setState({ files: fs });
      return;
    }
    if (id === "copy_clip" && p && typeof p.index === "number") {
      var item = (ctx.state.clips || [])[p.index];
      if (item) {
        ctx.clipboard.writeText(item.text);
        ctx.setState({ copiedId: item.id });
      }
      return;
    }
    if (id === "pin_clip" && p && typeof p.index === "number") {
      var cs = (ctx.state.clips || []).slice();
      if (cs[p.index]) {
        cs[p.index] = Object.assign({}, cs[p.index], { pinned: !cs[p.index].pinned });
        ctx.storage.set("clips", cs);
        ctx.setState({ clips: cs });
      }
      return;
    }
    if (id === "remove_clip" && p && typeof p.index === "number") {
      var next = (ctx.state.clips || []).slice();
      next.splice(p.index, 1);
      ctx.storage.set("clips", next);
      ctx.setState({ clips: next });
    }
  }
});
