/// JavaScript prelude evaluated in every plugin JSContext before plugin source (ui.*, ctx, dispatch shims).
enum JSPluginBootstrap {
    static let script = """
    globalThis.__notchthingPlugin = null;
    globalThis.__ntState = {};
    globalThis.__ntDirty = false;
    globalThis.__ntAsyncDirty = false;
    globalThis.__ntSyncDepth = 0;
    globalThis.__ntInUserGesture = false;
    globalThis.__ntFetchCallbacks = {};
    globalThis.__ntFetchSeq = 1;
    globalThis.__ntNotesCallbacks = {};
    globalThis.__ntNotesSeq = 1;
    function __ntFlushAsyncMutation() {
      if (globalThis.__ntAsyncDirty && typeof __ntNotifyAsyncMutation === "function") {
        globalThis.__ntAsyncDirty = false;
        __ntNotifyAsyncMutation();
      }
    }
    function __ntResolveAsync(map, reqId, jsonStr, fallback) {
      var cb = map[reqId];
      delete map[reqId];
      if (cb) {
        var parsed = fallback;
        try { parsed = JSON.parse(jsonStr); } catch (e) {}
        cb(parsed);
        Promise.resolve().then(__ntFlushAsyncMutation);
      }
    }
    function __ntResolveFetch(reqId, jsonStr) {
      __ntResolveAsync(globalThis.__ntFetchCallbacks, reqId, jsonStr, { ok: false, status: 0, body: "Invalid response" });
    }
    function __ntResolveNotes(reqId, jsonStr) {
      __ntResolveAsync(globalThis.__ntNotesCallbacks, reqId, jsonStr, { ok: false, error: "Invalid notes response" });
    }
    globalThis.console = {
      log: function() { if (typeof __ntLog === "function") __ntLog("info", Array.prototype.slice.call(arguments).join(" ")); },
      warn: function() { if (typeof __ntLog === "function") __ntLog("warn", Array.prototype.slice.call(arguments).join(" ")); },
      error: function() { if (typeof __ntLog === "function") __ntLog("error", Array.prototype.slice.call(arguments).join(" ")); }
    };
    globalThis.definePlugin = function(def) {
      globalThis.__notchthingPlugin = def;
      globalThis.__ntState = Object.assign({}, def.initialState || {});
      return def;
    };
    globalThis.ui = {
      hstack: function(o, c) { return Object.assign({ type: "hstack", children: c || [] }, o || {}); },
      vstack: function(o, c) { return Object.assign({ type: "vstack", children: c || [] }, o || {}); },
      grid: function(o, c) { return Object.assign({ type: "grid", columns: 2, children: c || [] }, o || {}); },
      scroll: function(o, c) { return Object.assign({ type: "scroll", children: c || [] }, o || {}); },
      spacer: function(m) { return { type: "spacer", minLength: m }; },
      text: function(v, o) { return Object.assign({ type: "text", value: String(v) }, o || {}); },
      icon: function(s, o) {
        var sym = (o && o.tiled && String(s).indexOf("tile:") !== 0) ? ("tile:" + s) : s;
        return Object.assign({ type: "icon", sfSymbol: sym }, o || {});
      },
      brand: function(n, o) {
        var pfx = (o && o.tiled) ? "brand:tile:" : "brand:";
        return { type: "icon", sfSymbol: pfx + n, color: (o && o.color) || "primary", size: (o && o.size) || 12 };
      },
      status: function(k, o) { return { type: "icon", sfSymbol: "status:" + k, size: (o && o.size) || 13 }; },
      segmented: function(opts) {
        return {
          type: "hstack", align: "center", spacing: 6,
          children: (opts || []).map(function(o) {
            return { type: "button", label: o.label || "", style: o.active ? "primary" : "subtle", actionId: o.actionId };
          })
        };
      },
      orb: function(o) {
        var v = o && o.variant;
        var st = v === "amber_solid" ? "orb_amber_solid" : (v === "amber" ? "orb_amber" : "orb");
        return { type: "button", label: (o && o.label) || "", icon: o && o.icon, style: st, actionId: o && o.actionId, payload: o && o.payload };
      },
      image: function(s, o) { return Object.assign({ type: "image", src: s }, o || {}); },
      badge: function(l, o) { return Object.assign({ type: "badge", label: l }, o || {}); },
      progress: function(v, o) { return Object.assign({ type: "progress", value: Math.max(0, Math.min(1, Number(v) || 0)) }, o || {}); },
      ring: function(v, o) { return Object.assign({ type: "ring", value: Math.max(0, Math.min(1, Number(v) || 0)) }, o || {}); },
      ruler: function(v, o) { return Object.assign({ type: "ruler", value: Math.max(0, Math.min(1, Number(v) || 0)) }, o || {}); },
      slider: function(o) { return Object.assign({ type: "slider" }, o || {}); },
      toggle: function(o) { return Object.assign({ type: "toggle" }, o || {}); },
      input: function(o) { return Object.assign({ type: "input" }, o || {}); },
      waveform: function(a, c) { return { type: "waveform", active: Boolean(a), color: c || "green" }; },
      button: function(o) { return Object.assign({ type: "button", label: "" }, o || {}); },
      dropzone: function(l, a) { return { type: "dropzone", label: l, accepts: a || [] }; },
      heatmap: function(c, o) { return Object.assign({ type: "heatmap", cells: c || [] }, o || {}); },
      pager: function(cnt, idx, o) { return Object.assign({ type: "pager", count: cnt || 0, activeIndex: idx || 0 }, o || {}); },
      fileTiles: function(f, o) { return Object.assign({ type: "file_tiles", files: f || [] }, o || {}); },
      mosaic: function(it, o) { return Object.assign({ type: "mosaic", items: it || [] }, o || {}); },
      deck: function(it, idx, o) { return Object.assign({ type: "deck", items: it || [], activeIndex: idx || 0 }, o || {}); },
      hoverRow: function(o) { return Object.assign({ type: "hover_row", content: [], actions: [] }, o || {}); }
    };
    function __ntMakeCtx() {
      return {
        get state() { return globalThis.__ntState; },
        get preferences() { return typeof __ntGetPrefs === "function" ? JSON.parse(__ntGetPrefs()) : {}; },
        storage: {
          get: function(k) { return typeof __ntStorageGet === "function" ? JSON.parse(__ntStorageGet(String(k))) : null; },
          set: function(k, v) { if (typeof __ntStorageSet === "function") __ntStorageSet(String(k), JSON.stringify(v)); },
          delete: function(k) { if (typeof __ntStorageDelete === "function") __ntStorageDelete(String(k)); }
        },
        clipboard: {
          readText: function() { return typeof __ntClipboardRead === "function" ? __ntClipboardRead() : null; },
          writeText: function(t) { return typeof __ntClipboardWrite === "function" ? Boolean(__ntClipboardWrite(String(t))) : false; },
          pasteToActiveApp: function(t) { return typeof __ntClipboardPaste === "function" ? Boolean(__ntClipboardPaste(String(t))) : false; }
        },
        setState: function(patch) {
          globalThis.__ntState = Object.assign({}, globalThis.__ntState, patch || {});
          globalThis.__ntDirty = true;
          if (globalThis.__ntSyncDepth === 0) {
            globalThis.__ntAsyncDirty = true;
            Promise.resolve().then(__ntFlushAsyncMutation);
          }
        },
        notify: function(t, b) { __ntHostNotify(String(t || ""), String(b || "")); },
        openURL: function(u) { return typeof __ntOpenURL === "function" ? Boolean(__ntOpenURL(String(u))) : false; },
        fetch: function(u, o) {
          return new Promise(function(resolve) {
            if (typeof __ntFetchAsync !== "function") {
              resolve({ ok: false, status: 403, body: "Network disabled" });
              return;
            }
            var id = globalThis.__ntFetchSeq++;
            globalThis.__ntFetchCallbacks[id] = resolve;
            __ntFetchAsync(
              id,
              String(u),
              String((o && o.method) || "GET"),
              JSON.stringify((o && o.headers) || {}),
              (o && o.body != null) ? String(o.body) : ""
            );
          });
        },
        log: function(m) { if (typeof __ntLog === "function") __ntLog("info", String(m)); },
        notes: {
          list: function(o) { return __ntCallNotes("list", o || {}); },
          create: function(o) { return __ntCallNotes("create", o || {}); },
          open: function(id) { return __ntCallNotes("open", { id: String(id || "") }); },
          delete: function(id) { return __ntCallNotes("delete", { id: String(id || "") }); }
        },
        files: {
          open: function(p) { return typeof __ntFileOp === "function" ? Boolean(__ntFileOp("open", String(p || ""))) : false; },
          quickLook: function(p) { return typeof __ntFileOp === "function" ? Boolean(__ntFileOp("quickLook", String(p || ""))) : false; },
          share: function(p) { return typeof __ntFileOp === "function" ? Boolean(__ntFileOp("share", String(p || ""))) : false; }
        }
      };
    }
    function __ntCallNotes(op, payload) {
      return new Promise(function(resolve) {
        if (typeof __ntNotesAsync !== "function") {
          resolve({ ok: false, error: "Notes capability unavailable" });
          return;
        }
        var id = globalThis.__ntNotesSeq++;
        globalThis.__ntNotesCallbacks[id] = resolve;
        __ntNotesAsync(id, String(op), JSON.stringify(payload || {}));
      });
    }
    function __ntRenderCollapsed() {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.renderCollapsed !== "function") return "null";
      var r = p.renderCollapsed(globalThis.__ntState, __ntMakeCtx());
      return r ? JSON.stringify(r) : "null";
    }
    function __ntRenderExpanded() {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.renderExpanded !== "function") return "null";
      var r = p.renderExpanded(globalThis.__ntState, __ntMakeCtx());
      return r ? JSON.stringify(r) : "null";
    }
    function __ntRenderCard() {
      var p = globalThis.__notchthingPlugin;
      if (!p) return "null";
      var fn = typeof p.renderCard === "function" ? p.renderCard : p.renderExpanded;
      if (typeof fn !== "function") return "null";
      var r = fn.call(p, globalThis.__ntState, __ntMakeCtx());
      return r ? JSON.stringify(r) : "null";
    }
    function __ntDispatchTick() {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.onTick !== "function") return false;
      globalThis.__ntDirty = false;
      globalThis.__ntSyncDepth++;
      try { p.onTick(__ntMakeCtx()); }
      finally { globalThis.__ntSyncDepth--; }
      return Boolean(globalThis.__ntDirty);
    }
    function __ntDispatchAction(id, payload) {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.onAction !== "function") return;
      var prevGesture = globalThis.__ntInUserGesture;
      globalThis.__ntInUserGesture = true;
      globalThis.__ntSyncDepth++;
      try { p.onAction(id, payload, __ntMakeCtx()); }
      finally {
        globalThis.__ntSyncDepth--;
        globalThis.__ntInUserGesture = prevGesture;
      }
    }
    function __ntDispatchDrop(payload) {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.onDrop !== "function") return;
      globalThis.__ntSyncDepth++;
      try { p.onDrop(payload, __ntMakeCtx()); }
      finally { globalThis.__ntSyncDepth--; }
    }
    function __ntDispatchKey(key) {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.onKeyDown !== "function") return false;
      var prevGesture = globalThis.__ntInUserGesture;
      globalThis.__ntInUserGesture = true;
      globalThis.__ntSyncDepth++;
      try { return Boolean(p.onKeyDown(key, __ntMakeCtx())); }
      finally {
        globalThis.__ntSyncDepth--;
        globalThis.__ntInUserGesture = prevGesture;
      }
    }
    function __ntDispatchMCP(toolName, args) {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.onMCP !== "function") return JSON.stringify({ ok: false, error: "No onMCP handler" });
      globalThis.__ntSyncDepth++;
      try {
        var out = p.onMCP(toolName, args || {}, __ntMakeCtx());
        return JSON.stringify(out === undefined ? { ok: true } : out);
      } finally {
        globalThis.__ntSyncDepth--;
      }
    }
    function __ntDispatchEvent(name, payload) {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.onEvent !== "function") return false;
      globalThis.__ntDirty = false;
      globalThis.__ntSyncDepth++;
      try { p.onEvent(name, payload, __ntMakeCtx()); }
      finally { globalThis.__ntSyncDepth--; }
      return Boolean(globalThis.__ntDirty);
    }
    function __ntDispatchLifecycle(hook) {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p[hook] !== "function") return;
      globalThis.__ntSyncDepth++;
      try { p[hook](__ntMakeCtx()); }
      finally { globalThis.__ntSyncDepth--; }
    }
    """
}
