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

var MOSAIC_MAX = 6; // tiles the open page draws
var COPIED_MS = 1400;
var UNDO_MS = 8000;
var PAUSE_MS = 30 * 60000;

function setItems(ctx, items, patch) {
  ctx.storage.set("items", items);
  ctx.setState(Object.assign({ items: items }, patch || {}));
}

function pinnedFirst(items) {
  return items.filter(function (x) { return x.pinned; }).concat(items.filter(function (x) { return !x.pinned; }));
}

function sameThing(a, b) {
  if (a.path && b.path) return a.path === b.path;
  return (a.raw || a.title) === (b.raw || b.title);
}

function pushItem(ctx, item) {
  var items = ctx.state.items || [];
  // Copying something again moves it to the front, but it stays the same item: still pinned, still selected.
  var known = items.find(function (x) { return sameThing(x, item); });
  if (known) {
    item.id = known.id;
    item.pinned = known.pinned;
  }
  items = pinnedFirst([item].concat(items.filter(function (x) { return !sameThing(x, item); })));
  var loose = 0;
  setItems(ctx, items.filter(function (x) { return x.pinned || ++loose <= 20; }), { deckIndex: 0 });
}

/// Takes items out and keeps them for Undo. Several removals in a row can all be undone together.
function removeItems(ctx, ids, verb) {
  var items = ctx.state.items.slice();
  var old = ctx.state.removed;
  var entries = old ? old.entries.slice() : [];
  if (old && old.verb !== verb) verb = "removed";
  for (var i = items.length - 1; i >= 0; i--) {
    if (ids.indexOf(items[i].id) === -1) continue;
    entries.push({ item: items[i], index: i });
    items.splice(i, 1);
  }
  setItems(ctx, items, { removed: { entries: entries, verb: verb, until: Date.now() + UNDO_MS }, previewId: "" });
}

/// Puts removed items back into today's list, so anything copied since stays.
function undoRemove(ctx) {
  var items = ctx.state.items.slice();
  ctx.state.removed.entries.slice().reverse().forEach(function (e) {
    if (!items.some(function (x) { return sameThing(x, e.item); })) items.splice(Math.min(e.index, items.length), 0, e.item);
  });
  setItems(ctx, pinnedFirst(items), { removed: null });
}

function layoutOf(s, ctx) {
  return (ctx && ctx.preferences && ctx.preferences.layout) || s.layout || "mosaic";
}

/// What the arrow keys can reach: only items that are on screen.
function reachable(s, ctx) {
  var items = filteredItems(s);
  return layoutOf(s, ctx) === "deck" ? items : items.slice(0, MOSAIC_MAX);
}

/// The item the keyboard acts on, or -1. In the deck that is the front card.
function selectedIndex(s, ctx) {
  var items = reachable(s, ctx);
  if (layoutOf(s, ctx) === "deck") return Math.min(items.length - 1, s.deckIndex || 0);
  return items.findIndex(function (x) { return x.id === s.selectedId; });
}

function select(ctx, index) {
  var item = reachable(ctx.state, ctx)[index];
  ctx.setState({ selectedId: item ? item.id : "", deckIndex: Math.max(0, index) });
}

function copyItem(ctx, item) {
  ctx.clipboard.writeText(item.raw || item.title);
  ctx.setState({ copiedId: item.id, copiedUntil: Date.now() + COPIED_MS });
}

function countLabel(n, word) {
  return n + " " + word + (n === 1 ? "" : "s");
}

function clockTime(ms) {
  var d = new Date(ms);
  var h = d.getHours();
  var m = d.getMinutes();
  return (h < 10 ? "0" + h : h) + ":" + (m < 10 ? "0" + m : m);
}

var itemSeq = 0;
function nextId(prefix) {
  return prefix + "-" + Date.now() + "-" + (++itemSeq);
}

function visualItemsWithFlags(items, s) {
  return items.map(function (it) {
    return Object.assign({}, it, {
      copied: Boolean(s.copiedId && it.id === s.copiedId),
      selected: Boolean(s.selectedId && it.id === s.selectedId)
    });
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
    copiedUntil: 0,
    selectedId: "",
    removed: null,
    pausedUntil: 0,
    searching: false,
    query: ""
  },

  onMount: function (ctx) {
    var saved = ctx.storage.get("items");
    var prefLayout = (ctx.preferences && ctx.preferences.layout) || "mosaic";
    ctx.setState({
      items: Array.isArray(saved) ? saved : [],
      layout: prefLayout,
      pausedUntil: Number(ctx.storage.get("pausedUntil")) || 0
    });
  },

  onTick: function (ctx) {
    var s = ctx.state;
    var now = Date.now();
    if (s.copiedId && now >= s.copiedUntil) ctx.setState({ copiedId: "" });
    if (s.removed && now >= s.removed.until) ctx.setState({ removed: null });
    if (s.pausedUntil && now >= s.pausedUntil) ctx.setState({ pausedUntil: 0 });
  },

  renderCollapsed: function (s) {
    var items = s.items || [];
    if (!items.length) return null;
    var filesOnly = items.every(function (x) { return Boolean(x.path); });
    var label = countLabel(items.length, filesOnly ? "file" : "item");
    return {
      left: ui.icon("tray.and.arrow.down.fill", { color: "blue", size: 12 }),
      right: ui.text(label, { size: "xs", mono: true, color: "blue" }),
      priority: 50,
      accentColor: "blue"
    };
  },

  renderCard: function (s, ctx) {
    var layout = layoutOf(s, ctx);
    var items = visualItemsWithFlags(s.items || [], { copiedId: s.copiedId });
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
    var layout = layoutOf(s, ctx);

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
      if (target) {
        var full = target.raw || target.title;
        return ui.vstack({ align: "leading", spacing: 10 }, [
          ui.hstack({ align: "center", spacing: 8 }, [
            ui.button({ label: "Back", icon: "chevron.left", style: "ghost", actionId: "close_preview" }),
            ui.spacer(),
            ui.button({ label: target.id === s.copiedId ? "Copied" : "Copy", style: "primary", actionId: "copy_preview" })
          ]),
          ui.text(full.length > 4000 ? full.slice(0, 4000) + "…" : full, { size: "xs", mono: target.kind === "code", color: "primary", lines: 200 })
        ]);
      }
    }

    var paused = s.pausedUntil > 0;
    var controls = [];
    if (s.removed) {
      controls.push(
        ui.text(s.removed.entries.length + " " + s.removed.verb, { size: "xs", color: "muted", lines: 1 }),
        ui.button({ label: "Undo", style: "chip", a11yLabel: "Undo " + s.removed.verb, actionId: "undo_remove" })
      );
    }
    if (items.length > 4 || s.searching) {
      controls.push(ui.button({ icon: s.searching ? "xmark" : "magnifyingglass", style: "icon_halo", active: Boolean(s.searching), a11yLabel: s.searching ? "Close search" : "Search Pocket", actionId: "toggle_search" }));
    }
    controls.push(ui.button({
      icon: paused ? "play.fill" : "pause.fill",
      style: "icon_halo",
      color: paused ? "amber" : undefined,
      active: paused,
      a11yLabel: paused ? "Save copies again" : "Stop saving copies for 30 minutes",
      actionId: "toggle_pause"
    }));
    // Clear also takes what a search hides, so it is not offered during one.
    if (!s.searching && !s.removed && items.some(function (x) { return !x.pinned; })) {
      controls.push(ui.button({ label: "Clear", style: "ghost", actionId: "clear_all" }));
    }
    var header = ui.hstack({ align: "center", spacing: 8 }, [
      ui.text("Pocket", { size: "md", weight: "semibold", color: "primary" }),
      ui.text(String(items.length), { size: "xs", mono: true, color: "muted" }),
      paused ? ui.text("Not saving copies until " + clockTime(s.pausedUntil), { size: "xs", color: "amber", lines: 1 }) : ui.spacer(0),
      ui.spacer()
    ].concat(controls));

    var rows = [header];
    if (s.searching) {
      rows.push(ui.input({ placeholder: "Filter Pocket...", value: s.query || "", actionId: "query_change" }));
    }
    var query = String(s.query || "").trim();
    if (query && !filteredItems(s).length) {
      rows.push(ui.text("Nothing matches \"" + query + "\"", { size: "xs", color: "muted", lines: 1 }));
      return ui.vstack({ align: "leading", spacing: 10 }, rows);
    }

    var visible = visualItemsWithFlags(filteredItems(s), s);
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
    // A selection left from last time would be easy to miss.
    if (name === "hud:open") ctx.setState({ selectedId: "" });
    if (name !== "clipboard:change" || !payload || ctx.state.pausedUntil > Date.now()) return;
    if (payload.kind === "image" && payload.path) {
      pushItem(ctx, {
        id: nextId("img"),
        kind: "image",
        title: "Screenshot " + clockTime(Date.now()),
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
    if (id === "undo_remove") {
      if (ctx.state.removed) undoRemove(ctx);
      return;
    }
    if (id === "toggle_pause") {
      var until = ctx.state.pausedUntil ? 0 : Date.now() + PAUSE_MS;
      ctx.storage.set("pausedUntil", until);
      ctx.setState({ pausedUntil: until });
      return;
    }
    if (id === "copy_preview") {
      var shown = items.find(function (x) { return x.id === ctx.state.previewId; });
      if (shown) copyItem(ctx, shown);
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
        copyItem(ctx, target);
      }
      return;
    }
    if (id === "pin_item" && p && typeof p.index === "number" && visible[p.index]) {
      var pid = visible[p.index].id;
      var updated = items.map(function (it) {
        return it.id === pid ? Object.assign({}, it, { pinned: !it.pinned }) : it;
      });
      setItems(ctx, updated);
      return;
    }
    if (id === "remove_file" && p && typeof p.index === "number" && visible[p.index]) {
      removeItems(ctx, [visible[p.index].id], "deleted");
      return;
    }
    if (id === "clear_all") {
      removeItems(ctx, items.filter(function (it) { return !it.pinned; }).map(function (it) { return it.id; }), "cleared");
    }
  },

  onKeyDown: function (key, ctx) {
    var s = ctx.state;
    var shown = s.previewId && s.items.find(function (x) { return x.id === s.previewId; });
    var visible = reachable(s, ctx);
    var idx = selectedIndex(s, ctx);
    if (!shown && visible.length && (key === "arrowLeft" || key === "arrowRight")) {
      if (idx < 0) select(ctx, key === "arrowRight" ? 0 : visible.length - 1);
      else select(ctx, (idx + (key === "arrowRight" ? 1 : -1) + visible.length) % visible.length);
      return true;
    }
    // Everything below acts on one item, and only on one the person can see is chosen.
    var target = shown || visible[idx];
    if (!target) return false;
    if (key === "space") {
      if (target.path) ctx.files.quickLook(target.path);
      else ctx.setState({ previewId: shown ? "" : target.id });
      return true;
    }
    if (key === "enter") {
      if (target.path) ctx.files.open(target.path);
      else if (!ctx.clipboard.pasteToActiveApp(target.raw || target.title)) copyItem(ctx, target);
      return true;
    }
    if (key === "delete") {
      removeItems(ctx, [target.id], "deleted");
      if (!shown) select(ctx, Math.min(idx, reachable(ctx.state, ctx).length - 1));
      return true;
    }
    return false;
  }
});
