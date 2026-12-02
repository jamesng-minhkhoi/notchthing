function classifyText(raw) {
  var t = String(raw || "").trim();
  if (/^#[0-9a-f]{6}$/i.test(t)) return { kind: "color", title: t, subtitle: "Color" };
  if (/^https?:\/\/\S+$/i.test(t)) {
    var host = t.replace(/^https?:\/\/(www\.)?/i, "").split("/")[0];
    var rest = t.replace(/^https?:\/\/[^/]+/i, "") || "/";
    return { kind: "url", title: rest === "/" ? host : rest, subtitle: host, raw: t };
  }
  if (/[{};=>]|^(git|npm|swift|node|cd|ls|cat|grep)\s/.test(t)) {
    return { kind: "code", title: t, subtitle: "Code" };
  }
  return { kind: "text", title: t, subtitle: "Text" };
}

function classifyFile(path, name) {
  var n = name || (path ? path.split("/").pop() : "Untitled") || "Untitled";
  var ext = n.split(".").pop().toLowerCase();
  if (["png", "jpg", "jpeg", "webp", "heic", "gif"].indexOf(ext) !== -1) {
    return { kind: "image", title: n, path: path };
  }
  if (ext === "pdf") {
    return { kind: "pdf", title: n, path: path };
  }
  return { kind: "file", title: n, path: path };
}

function pushItem(ctx, item) {
  var items = (ctx.state.items || []).slice();
  items = items.filter(function (x) {
    if (item.path && x.path) return x.path !== item.path;
    return (x.raw || x.title) !== (item.raw || item.title);
  });
  items.unshift(item);
  var pinned = items.filter(function (x) { return x.pinned; });
  var unpinned = items.filter(function (x) { return !x.pinned; }).slice(0, Math.max(0, 20 - pinned.length));
  var next = pinned.concat(unpinned);
  ctx.storage.set("items", next);
  ctx.setState({ items: next, deckIndex: 0, previewId: "", copiedId: "" });
}

var itemSeq = 0;
function nextId(prefix) {
  return prefix + "-" + Date.now() + "-" + (++itemSeq);
}

function visualItemsWithFlags(items, copiedId) {
  return items.map(function (it) {
    return Object.assign({}, it, { copied: Boolean(copiedId && it.id === copiedId) });
  });
}

function filteredItems(s) {
  var items = s.items || [];
  var q = String(s.query || "").trim().toLowerCase();
  if (!q) return items;
  return items.filter(function (it) {
    return (it.title || "").toLowerCase().indexOf(q) !== -1
      || (it.subtitle || "").toLowerCase().indexOf(q) !== -1;
  });
}

definePlugin({
  initialState: {
    items: [],
    layout: "mosaic",
    deckIndex: 0,
    previewId: "",
    copiedId: "",
    searching: false,
    query: ""
  },

  onMount: function (ctx) {
    var saved = ctx.storage.get("items");
    var prefLayout = (ctx.preferences && ctx.preferences.layout) || "mosaic";
    ctx.setState({
      items: Array.isArray(saved) ? saved : [],
      layout: prefLayout
    });
  },

  renderCollapsed: function (s) {
    var items = s.items || [];
    if (!items.length) return null;
    var filesOnly = items.every(function (x) { return Boolean(x.path); });
    var label = filesOnly ? items.length + " files" : items.length + " items";
    return {
      left: ui.icon("tray.and.arrow.down.fill", { color: "blue", size: 12 }),
      right: ui.text(label, { size: "xs", mono: true, color: "blue" }),
      priority: 50,
      accentColor: "blue"
    };
  },

  renderCard: function (s, ctx) {
    var layout = (ctx && ctx.preferences && ctx.preferences.layout) || s.layout || "mosaic";
    var items = visualItemsWithFlags(s.items || [], s.copiedId);
    if (layout === "deck") {
      return ui.deck(items, s.deckIndex || 0, {
        compact: true,
        actionId: "activate_item",
        emptyTitle: "Drop files or press ⌘C",
        emptySubtitle: "Screenshots, PDFs, links & colors"
      });
    }
    return ui.mosaic(items, {
      columns: 2,
      compact: true,
      actionId: "activate_item",
      emptyTitle: "Drop files or press ⌘C",
      emptySubtitle: "Screenshots, PDFs, links & colors"
    });
  },

  renderExpanded: function (s, ctx) {
    var items = s.items || [];
    var layout = (ctx && ctx.preferences && ctx.preferences.layout) || s.layout || "mosaic";

    if (s.previewId) {
      var target = items.find(function (x) { return x.id === s.previewId; });
      if (target && target.path) {
        return ui.vstack({ align: "leading", spacing: 10 }, [
          ui.hstack({ align: "center", spacing: 8 }, [
            ui.button({ label: "Back", icon: "chevron.left", style: "ghost", actionId: "close_preview" }),
            ui.text(target.title, { size: "sm", weight: "semibold", color: "primary", lines: 1 }),
            ui.spacer()
          ]),
          ui.deck([target], 0, { compact: false }),
          ui.hstack({ align: "center", spacing: 8 }, [
            ui.button({ label: "Quick Look", style: "primary", actionId: "quick_look", payload: { path: target.path } }),
            ui.button({ label: "Share", icon: "square.and.arrow.up", style: "subtle", actionId: "share_file", payload: { path: target.path } }),
            ui.button({ label: "Copy Path", style: "subtle", actionId: "copy_path", payload: { path: target.path } })
          ])
        ]);
      }
    }

    var header = ui.hstack({ align: "center", spacing: 8 }, [
      ui.text("Pocket", { size: "md", weight: "semibold", color: "primary" }),
      ui.text(String(items.length), { size: "xs", mono: true, color: "muted" }),
      ui.spacer(),
      items.length > 4
        ? ui.button({ icon: s.searching ? "xmark" : "magnifyingglass", style: "icon_halo", active: Boolean(s.searching), a11yLabel: "Search Pocket", actionId: "toggle_search" })
        : ui.spacer(0),
      ui.button({ label: "Clear", style: "ghost", actionId: "clear_all" })
    ]);

    var rows = [header];
    if (s.searching) {
      rows.push(ui.input({ placeholder: "Filter Pocket...", value: s.query || "", actionId: "query_change" }));
    }

    var visible = visualItemsWithFlags(filteredItems(s), s.copiedId);
    if (layout === "deck") {
      rows.push(ui.deck(visible, s.deckIndex || 0, {
        compact: false,
        actionId: "activate_item",
        stepActionId: "step_deck",
        pinActionId: "pin_item",
        removeActionId: "remove_file",
        emptyTitle: "Drop files or press ⌘C",
        emptySubtitle: "Screenshots, PDFs, links & colors"
      }));
    } else {
      rows.push(ui.mosaic(visible, {
        columns: 2,
        compact: false,
        actionId: "activate_item",
        pinActionId: "pin_item",
        removeActionId: "remove_file",
        emptyTitle: "Drop files or press ⌘C",
        emptySubtitle: "Screenshots, PDFs, links & colors"
      }));
    }
    return ui.vstack({ align: "leading", spacing: 10 }, rows);
  },

  onEvent: function (name, payload, ctx) {
    if (name !== "clipboard:change" || !payload) return;
    if (payload.kind === "image" && payload.path) {
      var d = new Date();
      var hh = d.getHours();
      var mm = d.getMinutes();
      var stamp = (hh < 10 ? "0" + hh : hh) + ":" + (mm < 10 ? "0" + mm : mm);
      pushItem(ctx, {
        id: nextId("img"),
        kind: "image",
        title: "Screenshot " + stamp,
        path: payload.path,
        pinned: false
      });
      return;
    }
    if (payload.text) {
      var info = classifyText(payload.text);
      pushItem(ctx, {
        id: nextId("txt"),
        kind: info.kind,
        title: info.title,
        subtitle: info.subtitle,
        raw: info.raw || info.title,
        pinned: false
      });
    }
  },

  onDrop: function (p, ctx) {
    if (!p) return;
    if (p.kind === "drop:text" || p.kind === "drop:url") {
      var info = classifyText(p.value);
      pushItem(ctx, {
        id: nextId("drp"),
        kind: info.kind,
        title: info.title,
        subtitle: info.subtitle,
        raw: info.raw || info.title,
        pinned: false
      });
      return;
    }
    var fileItem = classifyFile(p.value, p.fileName);
    pushItem(ctx, {
      id: nextId("file"),
      kind: fileItem.kind,
      title: fileItem.title,
      path: fileItem.path,
      pinned: false
    });
  },

  onAction: function (id, p, ctx) {
    var visible = filteredItems(ctx.state);
    var items = (ctx.state.items || []).slice();

    if (id === "preferences_changed") {
      ctx.setState({ layout: (ctx.preferences && ctx.preferences.layout) || "mosaic" });
      return;
    }
    if (id === "toggle_search") {
      ctx.setState({ searching: !ctx.state.searching, query: "" });
      return;
    }
    if (id === "query_change" && p && typeof p.value === "string") {
      ctx.setState({ query: p.value });
      return;
    }
    if (id === "step_deck" && p && typeof p.delta === "number" && visible.length) {
      var nextIdx = ((ctx.state.deckIndex || 0) + p.delta + visible.length) % visible.length;
      ctx.setState({ deckIndex: nextIdx });
      return;
    }
    if (id === "close_preview") {
      ctx.setState({ previewId: "" });
      return;
    }
    if (id === "quick_look" && p && p.path) {
      ctx.files.quickLook(p.path);
      return;
    }
    if (id === "share_file" && p && p.path) {
      ctx.files.share(p.path);
      return;
    }
    if (id === "copy_path" && p && p.path) {
      ctx.clipboard.writeText(p.path);
      ctx.setState({ previewId: "" });
      return;
    }
    if (id === "activate_item" && p && typeof p.index === "number" && visible[p.index]) {
      var target = visible[p.index];
      if (target.path) {
        ctx.setState({ previewId: target.id });
      } else {
        ctx.clipboard.writeText(target.raw || target.title);
        ctx.setState({ copiedId: target.id });
      }
      return;
    }
    if (id === "pin_item" && p && typeof p.index === "number" && visible[p.index]) {
      var pid = visible[p.index].id;
      var updated = items.map(function (it) {
        return it.id === pid ? Object.assign({}, it, { pinned: !it.pinned }) : it;
      });
      ctx.storage.set("items", updated);
      ctx.setState({ items: updated });
      return;
    }
    if (id === "remove_file" && p && typeof p.index === "number" && visible[p.index]) {
      var rid = visible[p.index].id;
      var rem = items.filter(function (it) { return it.id !== rid; });
      ctx.storage.set("items", rem);
      ctx.setState({ items: rem, deckIndex: 0, previewId: "" });
      return;
    }
    if (id === "clear_all") {
      var pinned = items.filter(function (it) { return it.pinned; });
      ctx.storage.set("items", pinned);
      ctx.setState({ items: pinned, deckIndex: 0, previewId: "", copiedId: "" });
    }
  },

  onKeyDown: function (key, ctx) {
    var items = ctx.state.items || [];
    var visible = filteredItems(ctx.state);
    if (!visible.length) return false;
    var idx = Math.max(0, Math.min(visible.length - 1, ctx.state.deckIndex || 0));
    var target = visible[idx];
    if (key === "arrowLeft" || key === "arrowRight") {
      var delta = key === "arrowRight" ? 1 : -1;
      ctx.setState({ deckIndex: (idx + delta + visible.length) % visible.length });
      return true;
    }
    if (key === "space") {
      if (target.path) {
        ctx.files.quickLook(target.path);
      } else {
        ctx.setState({ previewId: ctx.state.previewId === target.id ? "" : target.id });
      }
      return true;
    }
    if (key === "enter") {
      if (target.path) {
        ctx.files.open(target.path);
      } else if (!ctx.clipboard.pasteToActiveApp(target.raw || target.title)) {
        ctx.setState({ copiedId: target.id });
      }
      return true;
    }
    if (key === "delete") {
      var rem = items.filter(function (it) { return it.id !== target.id; });
      ctx.storage.set("items", rem);
      ctx.setState({ items: rem, deckIndex: 0, previewId: "" });
      return true;
    }
    return false;
  }
});
