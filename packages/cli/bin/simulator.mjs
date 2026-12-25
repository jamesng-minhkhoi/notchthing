import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";

function createUIBridge() {
  return {
    hstack: (o, c) => Object.assign({ type: "hstack", children: c || [] }, o || {}),
    vstack: (o, c) => Object.assign({ type: "vstack", children: c || [] }, o || {}),
    grid: (o, c) => Object.assign({ type: "grid", children: c || [] }, o || {}),
    scroll: (o, c) => Object.assign({ type: "scroll", children: c || [] }, o || {}),
    spacer: (m) => ({ type: "spacer", minLength: m }),
    text: (v, o) => Object.assign({ type: "text", value: String(v) }, o || {}),
    icon: (s, o) => Object.assign({ type: "icon", sfSymbol: o?.tiled && !String(s).startsWith("tile:") ? "tile:" + s : s }, o || {}),
    brand: (n, o) => ({ type: "icon", sfSymbol: `${o?.tiled ? "brand:tile:" : "brand:"}${n}`, color: o?.color ?? "primary", size: o?.size ?? 12 }),
    status: (k, o) => ({ type: "icon", sfSymbol: `status:${k}`, size: o?.size ?? 13 }),
    image: (s, o) => Object.assign({ type: "image", src: s }, o || {}),
    badge: (l, o) => Object.assign({ type: "badge", label: l }, o || {}),
    progress: (v, o) => Object.assign({ type: "progress", value: Math.max(0, Math.min(1, Number(v) || 0)) }, o || {}),
    ring: (v, o) => Object.assign({ type: "ring", value: Math.max(0, Math.min(1, Number(v) || 0)) }, o || {}),
    ruler: (v, o) => Object.assign({ type: "ruler", value: Math.max(0, Math.min(1, Number(v) || 0)) }, o || {}),
    slider: (o) => Object.assign({ type: "slider" }, o || {}),
    toggle: (o) => Object.assign({ type: "toggle" }, o || {}),
    input: (o) => Object.assign({ type: "input" }, o || {}),
    waveform: (a, c) => ({ type: "waveform", active: Boolean(a), color: c || "green" }),
    button: (o) => Object.assign({ type: "button", label: "" }, o || {}),
    orb: (o) => ({ type: "button", label: o?.label ?? "", icon: o?.icon, style: o?.variant === "amber_solid" ? "orb_amber_solid" : o?.variant === "amber" ? "orb_amber" : "orb", actionId: o?.actionId }),
    segmented: (opts) => ({ type: "hstack", align: "center", spacing: 6, children: (opts || []).map((o) => ({ type: "button", label: o.label, style: o.active ? "primary" : "subtle", actionId: o.actionId })) }),
    dropzone: (l, a) => ({ type: "dropzone", label: l, accepts: a || [] }),
    heatmap: (c, o) => Object.assign({ type: "heatmap", cells: c || [] }, o || {}),
    pager: (cnt, idx, o) => Object.assign({ type: "pager", count: cnt || 0, activeIndex: idx || 0 }, o || {}),
    fileTiles: (f, o) => Object.assign({ type: "file_tiles", files: f || [] }, o || {}),
    mosaic: (it, o) => Object.assign({ type: "mosaic", items: it || [] }, o || {}),
    deck: (it, idx, o) => Object.assign({ type: "deck", items: it || [], activeIndex: idx || 0 }, o || {}),
    hoverRow: (o) => Object.assign({ type: "hover_row", content: [], actions: [] }, o || {}),
  };
}

function loadPluginSandbox(dir, manifest) {
  const source = fs.readFileSync(path.join(dir, manifest.entry), "utf8");
  let pluginDef = null;
  let state = {};
  const storage = new Map();
  const mockNotes = [
    { id: "n1", title: "Q4 Launch Checklist", snippet: "Finalize DMG signing", text: "Q4 Launch Checklist\nFinalize DMG signing\nUpload the appcast", folder: "Notes", timeLabel: "2m" },
    { id: "n2", title: "Habit Tracker ideas", snippet: "26-week heatmap", text: "Habit Tracker ideas\n26-week heatmap", folder: "Notes", timeLabel: "18m" },
  ];
  const logs = [];
  const prefs = {};
  for (const p of manifest.preferences || []) {
    prefs[p.key] = p.defaultValue;
  }

  const sandbox = {
    ui: createUIBridge(),
    definePlugin: (def) => {
      pluginDef = def;
      state = Object.assign({}, def.initialState || {});
    },
    console: { log: (...a) => logs.push(a.join(" ")), warn: (...a) => logs.push(a.join(" ")), error: (...a) => logs.push(a.join(" ")) },
    Date,
    Math,
    JSON,
    String,
    Number,
    Boolean,
    Array,
    Object,
  };
  vm.runInNewContext(source, sandbox, { timeout: 1000 });

  const makeCtx = () => ({
    get state() { return state; },
    get preferences() { return prefs; },
    storage: {
      get: (k) => (storage.has(k) ? storage.get(k) : null),
      set: (k, v) => storage.set(k, v),
      delete: (k) => storage.delete(k),
    },
    clipboard: { readText: () => "", writeText: () => true, pasteToActiveApp: () => true },
    setState: (patch) => { state = Object.assign({}, state, patch || {}); },
    notify: (t, b) => logs.push(`[Notify] ${t}: ${b}`),
    openURL: (u) => { logs.push(`[OpenURL] ${u}`); return true; },
    fetch: async () => ({ ok: false, status: 501, body: "Simulator mock fetch" }),
    notes: {
      list: async (o) => ({ ok: true, notes: mockNotes.slice(0, o?.limit || 6) }),
      create: async (o) => {
        const item = { id: "n-" + Date.now(), title: o?.title || "Untitled", snippet: o?.body || "", text: [o?.title, o?.body].filter(Boolean).join("\n"), folder: o?.folder || "Notes", timeLabel: "now" };
        mockNotes.unshift(item);
        return { ok: true, id: item.id };
      },
      open: async (id) => { logs.push(`[Apple Notes] Open ${id}`); return { ok: true }; },
      delete: async (id) => {
        const idx = mockNotes.findIndex((n) => n.id === id);
        if (idx >= 0) mockNotes.splice(idx, 1);
        return { ok: true };
      },
    },
    files: {
      open: (p) => { logs.push(`[Files] Open ${p}`); return true; },
      quickLook: (p) => { logs.push(`[Files] QuickLook ${p}`); return true; },
      share: (p) => { logs.push(`[Files] Share ${p}`); return true; },
    },
    log: (m) => logs.push(String(m)),
  });

  if (pluginDef?.onMount) pluginDef.onMount(makeCtx());

  return {
    snapshot() {
      if (!pluginDef) return { error: "Plugin did not call definePlugin()" };
      return {
        manifest,
        state,
        preferences: prefs,
        logs: logs.slice(-8),
        collapsed: pluginDef.renderCollapsed ? pluginDef.renderCollapsed(state, makeCtx()) : null,
        card: pluginDef.renderCard
          ? pluginDef.renderCard(state, makeCtx())
          : (pluginDef.renderExpanded ? pluginDef.renderExpanded(state, makeCtx()) : null),
        expanded: pluginDef.renderExpanded ? pluginDef.renderExpanded(state, makeCtx()) : null,
      };
    },
    setPref(key, value) {
      prefs[key] = value;
      pluginDef?.onAction?.("preferences_changed", { key, value }, makeCtx());
    },
    action(actionId, payload) {
      if (pluginDef?.onAction) pluginDef.onAction(actionId, payload, makeCtx());
    },
    event(name, payload) {
      if (pluginDef?.onEvent) pluginDef.onEvent(name, payload, makeCtx());
    },
    tick() {
      if (pluginDef?.onTick) pluginDef.onTick(makeCtx());
    },
  };
}

// String.raw keeps the \' escapes the page script needs; without it the page is a syntax error.
export const SIMULATOR_HTML = String.raw`<!DOCTYPE html>
<html lang="en"><head><meta charset="UTF-8"/><title>NotchThing Plugin Simulator</title>
<style>
  body{font-family:-apple-system,BlinkMacSystemFont,sans-serif;background:#07070a;color:#f5f5f7;margin:0;padding:24px;display:flex;flex-direction:column;align-items:center;gap:18px}
  .bar{display:flex;gap:8px;flex-wrap:wrap;justify-content:center}
  button{background:rgba(255,255,255,.1);border:1px solid rgba(255,255,255,.12);color:#fff;padding:6px 12px;border-radius:8px;font-size:12px;font-weight:600;cursor:pointer}
  button:hover{background:rgba(255,255,255,.18)}
  .row{display:flex;gap:20px;flex-wrap:wrap;justify-content:center;align-items:flex-start}
  .hud{background:#040406;border:1px solid rgba(255,255,255,.14);border-radius:22px;padding:16px 20px;box-shadow:0 20px 44px rgba(0,0,0,.7)}
  .hud.ded{width:460px}.hud.card{width:172px;min-height:172px}.hud.col{min-width:220px;border-radius:999px;padding:8px 16px;display:flex;align-items:center;justify-content:space-between;gap:16px}
  body{--ink:#f5f5f7;--primary:#f5f5f7;--secondary:rgba(255,255,255,.72);--muted:rgba(255,255,255,.45);--on:#050608;--green:#30d158;--amber:#ff9f0a;--blue:#5ac8fa;--purple:#bf5af2;--red:#ff453a;--gauge-primary:#f5f5f7;--gauge-secondary:rgba(255,255,255,.72);--gauge-muted:rgba(255,255,255,.45);--gauge-green:#30d158;--gauge-amber:#ff9f0a;--gauge-blue:#5ac8fa;--gauge-purple:#bf5af2;--heat-green:#30d158}
  .lbl{font-size:10px;text-transform:uppercase;letter-spacing:.08em;color:rgba(255,255,255,.45);margin-bottom:8px;text-align:center}
  pre{background:#111117;border:1px solid rgba(255,255,255,.08);border-radius:12px;padding:12px;font-size:11px;color:#9cdcfe;max-width:720px;width:100%;overflow:auto}
</style></head><body>
  <h2 id="title" style="margin:0;font-size:18px">NotchThing Simulator</h2>
  <div class="bar">
    <button onclick="send('/tick')">Tick (1s)</button>
    <button onclick="send('/event',{name:'processes',payload:[{pid:101,name:'claude',command:'claude',cwd:'~/app',cpu:14},{pid:102,name:'codex',command:'codex',cwd:'~/sdk',cpu:0}]})">Mock Processes</button>
    <button onclick="send('/event',{name:'usage',payload:[{id:'claude',agent:'Claude Code',brand:'claude',email:'dev@acme.dev',plan:'Max 5x',detail:'4 sessions today',sessionsToday:4,streakDays:12,sessionsLast30d:88,limits:[{label:'5-hour',percentUsed:62,resetsAt:Date.now()+78e5,updatedAt:Date.now()},{label:'Weekly',percentUsed:31,resetsAt:Date.now()+274e6,updatedAt:Date.now()}]}]})">Mock Usage</button>
    <button onclick="send('/event',{name:'telemetry',payload:{cpu:{totalPercent:28,userPercent:20,systemPercent:8,gpuPercent:14,cores:10},memory:{usedGB:16.2,totalGB:32,percent:51,swapGB:0,pressure:'Normal'},network:{iface:'en0',ip:'192.168.1.42',rxBytesPerSec:2400000,txBytesPerSec:400000,sessionRxBytes:4200000000,sessionTxBytes:680000000},disk:{freeGB:200,totalGB:512,usedPercent:61,readBytesPerSec:18000000,writeBytesPerSec:6000000},power:{batteryPercent:88,isCharging:false,watts:11.8,cycleCount:114,healthPercent:96},thermal:{state:'Nominal',tempC:52},fans:[{index:0,name:'Left Fan',rpm:1840,minRPM:1200,maxRPM:5800,mode:'auto'},{index:1,name:'Right Fan',rpm:1810,minRPM:1200,maxRPM:5800,mode:'auto'}],topProcesses:[{pid:4120,name:'Xcode',cpu:42,memoryMB:3890}]}})">Mock Telemetry</button>
    <button onclick="send('/event',{name:'system:sleep',payload:{}})">Mock Sleep</button>
    <button onclick="refresh()">↻ Reload</button>
  </div>
  <div class="bar" id="styleBar"></div>
  <div><div class="lbl">Collapsed Notch</div><div class="hud col" id="col"></div></div>
  <div class="row">
    <div><div class="lbl">Overview Card (172pt)</div><div class="hud card" id="card"></div></div>
    <div><div class="lbl">Dedicated View (460pt)</div><div class="hud ded" id="exp"></div></div>
  </div>
  <div class="bar" id="prefsBar" style="display:none"></div>
  <pre id="stateBox"></pre>
<script>
  const colors=Object.fromEntries(['primary','secondary','muted','green','amber','blue','purple','red'].map(k=>[k,'var(--'+k+')']));
  // Same rules as the app: gauges follow the style's accent (red stays red), heatmaps use its text color.
  const gauge=c=>c==='red'?'var(--red)':'var(--gauge-'+(c||'primary')+')';
  const soft=c=>'color-mix(in srgb,'+c+' 16%,transparent)';
  function esc(s){return String(s??'').replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/"/g,'&quot;');}
  function renderNode(n){
    if(!n)return'';
    if(n.type==='hstack')return'<div style="display:flex;align-items:center;gap:'+(n.spacing||6)+'px;width:100%">'+(n.children||[]).map(renderNode).join('')+'</div>';
    if(n.type==='vstack')return'<div style="display:flex;flex-direction:column;align-items:'+(n.align==='center'?'center':'stretch')+';gap:'+(n.spacing||6)+'px;width:100%">'+(n.children||[]).map(renderNode).join('')+'</div>';
    if(n.type==='grid')return'<div style="display:grid;grid-template-columns:repeat('+(n.columns||2)+',minmax(0,1fr));gap:'+(n.spacing||8)+'px;width:100%">'+(n.children||[]).map(renderNode).join('')+'</div>';
    if(n.type==='scroll')return'<div style="overflow:auto;max-height:'+(n.maxHeight||160)+'px;width:100%;display:flex;flex-direction:'+(n.axis==='horizontal'?'row':'column')+';gap:6px">'+(n.children||[]).map(renderNode).join('')+'</div>';
    if(n.type==='spacer')return'<div style="flex:1"></div>';
    if(n.type==='text'){const sz={xs:11,sm:12.5,md:14,lg:18,xl:26,hero:40}[n.size||'md']||13;return'<span style="font-size:'+sz+'px;font-weight:'+(n.weight==='semibold'||n.size==='hero'?600:n.weight==='medium'?500:400)+';color:'+(colors[n.color||'primary']||'var(--ink)')+';'+(n.mono?'font-family:ui-monospace,monospace;font-variant-numeric:tabular-nums':'')+'">'+esc(n.value)+'</span>';}
    if(n.type==='icon'){const c=colors[n.color||'primary']||'var(--ink)';if(String(n.sfSymbol).startsWith('tile:')){const sz=n.size||28;return'<span style="display:inline-grid;place-items:center;width:'+sz+'px;height:'+sz+'px;border-radius:8px;background:'+soft(c)+';color:'+c+';font-size:10px">'+esc(n.sfSymbol.slice(5,7))+'</span>';}return'<span style="font-size:11px;color:'+c+'">['+esc(n.sfSymbol)+']</span>';}
    if(n.type==='image')return'<img src="'+esc(n.src)+'" style="width:'+(n.size||36)+'px;height:'+(n.size||36)+'px;border-radius:'+(n.radius||8)+'px;object-fit:cover"/>';
    if(n.type==='badge')return'<span style="font-size:10.5px;padding:2px 8px;border-radius:999px;background:color-mix(in srgb,var(--ink) 10%,transparent);color:'+(colors[n.color||'green'])+'">● '+esc(n.label)+'</span>';
    if(n.type==='progress')return'<div style="width:100%;height:4px;border-radius:99px;background:color-mix(in srgb,var(--ink) 12%,transparent)"><div style="height:100%;border-radius:99px;width:'+Math.round((n.value||0)*100)+'%;background:'+gauge(n.color||'primary')+'"></div></div>';
    if(n.type==='ring')return'<div style="width:'+(n.size||68)+'px;height:'+(n.size||68)+'px;border-radius:50%;border:4px solid '+gauge(n.color||'amber')+';display:flex;align-items:center;justify-content:center;font-weight:700;font-size:13px">'+esc(n.label||'')+'</div>';
    if(n.type==='ruler'){const k=n.ticks||41,f=Math.round((n.value||0)*k);return'<div style="display:flex;align-items:flex-end;justify-content:space-between;width:100%;height:18px">'+Array.from({length:k},(_,i)=>'<span style="width:1.5px;height:'+(i%5===0?14:8)+'px;background:'+(i<f?gauge(n.color||'amber'):'color-mix(in srgb,var(--ink) 18%,transparent)')+'"></span>').join('')+'</div>';}
    if(n.type==='slider')return'<input type="range" min="'+(n.min??0)+'" max="'+(n.max??1)+'" step="0.01" value="'+(n.value||0)+'" onchange="send(\'/action\',{actionId:\''+n.actionId+'\',payload:{value:Number(this.value)}})" style="width:100%">';
    if(n.type==='toggle')return'<label style="display:flex;align-items:center;gap:8px;font-size:12px;width:100%"><span>'+esc(n.label)+'</span><input type="checkbox" '+(n.value?'checked':'')+' onchange="send(\'/action\',{actionId:\''+n.actionId+'\',payload:{value:this.checked}})" style="margin-left:auto"></label>';
    if(n.type==='input')return'<input type="text" placeholder="'+esc(n.placeholder)+'" value="'+esc(n.value)+'" oninput="send(\'/action\',{actionId:\''+n.actionId+'\',payload:{value:this.value}})" onkeydown="if(event.key===\'Enter\'&&\''+(n.submitActionId||'')+'\')send(\'/action\',{actionId:\''+(n.submitActionId||'')+'\',payload:{value:this.value}})" style="flex:1;background:color-mix(in srgb,var(--ink) 8%,transparent);border:0;border-radius:8px;padding:6px 10px;color:var(--ink);font-size:12px">';
    if(n.type==='waveform')return'<span style="color:'+gauge(n.color||'green')+';font-size:12px">'+(n.active?'ılılı':'....')+'</span>';
    if(n.type==='dropzone')return'<div style="border:1px dashed color-mix(in srgb,var(--ink) 24%,transparent);border-radius:10px;padding:16px;text-align:center;font-size:11.5px;color:color-mix(in srgb,var(--ink) 75%,transparent)">'+esc(n.label)+'</div>';
    if(n.type==='heatmap'){const rows=n.rows||7,sz=n.cellSize||10,g=n.spacing||2.5,col='var(--heat-'+(n.color||'green')+')'||'var(--green)',lbs=n.cellLabels||[];return'<div style="display:grid;grid-auto-flow:column;grid-template-rows:repeat('+rows+','+sz+'px);grid-auto-columns:'+sz+'px;gap:'+g+'px">'+(n.cells||[]).map((v,i)=>'<i title="'+esc(lbs[i]||'')+'" style="display:block;border-radius:3px;background:'+(v<0?'transparent':v>0?col:soft(col))+';'+(n.todayIndex===i?'outline:1px solid color-mix(in srgb,var(--ink) 50%,transparent);outline-offset:1px':'')+'"></i>').join('')+'</div>';}
    if(n.type==='pager'){const ds=n.dotColors||[];return'<div style="display:flex;gap:6px;align-items:center">'+Array.from({length:n.count||0},(_,i)=>{const cur=i===n.activeIndex,c=ds[i]?colors[ds[i]]:null;return'<button onclick="'+(n.actionId?"send('/action',{actionId:'"+n.actionId+"',payload:{index:"+i+"}})":'')+'" style="width:'+(cur?18:7)+'px;height:7px;padding:0;border-radius:99px;background:'+(c||'transparent')+';border:1.25px solid '+(c||'color-mix(in srgb,var(--ink) 35%,transparent)')+'"></button>';}).join('')+'</div>';}
    if(n.type==='file_tiles'){const fs=n.files||[];if(!fs.length)return'<div style="border:1px dashed color-mix(in srgb,var(--ink) 22%,transparent);border-radius:12px;padding:14px;text-align:center"><div style="font-size:11.5px;font-weight:600">'+esc(n.emptyTitle||'Drop files here')+'</div><div style="font-size:10.5px;color:color-mix(in srgb,var(--ink) 45%,transparent)">'+esc(n.emptySubtitle||'Drag out anywhere')+'</div></div>';return'<div style="display:flex;gap:8px;overflow:auto">'+fs.map((f,i)=>'<div style="padding:6px;border-radius:10px;background:color-mix(in srgb,var(--ink) 6%,transparent);font-size:10px">'+esc(f.name)+'</div>').join('')+'</div>';}
    if(n.type==='mosaic'){const it=n.items||[];if(!it.length)return'<div style="border:1px dashed color-mix(in srgb,var(--ink) 20%,transparent);border-radius:12px;padding:16px;text-align:center"><div style="font-size:11.5px;font-weight:600">'+esc(n.emptyTitle||'Drop files or press ⌘C')+'</div><div style="font-size:10px;color:color-mix(in srgb,var(--ink) 45%,transparent)">'+esc(n.emptySubtitle||'')+'</div></div>';return'<div style="display:grid;grid-template-columns:repeat('+(n.columns||2)+',1fr);gap:6px;width:100%">'+(n.compact?it.slice(0,4):it).map((x,i)=>'<div onclick="send(\'/action\',{actionId:\''+(n.actionId||'')+'\',payload:{index:'+i+'}})" style="padding:8px;border-radius:9px;'+(x.selected?'box-shadow:0 0 0 2px var(--ink);':'')+'background:'+(x.kind==='color'?x.title:'color-mix(in srgb,var(--ink) 6%,transparent)')+';color:'+(x.kind==='color'?'#050608':'var(--ink)')+';font-size:10.5px;cursor:pointer;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">'+(x.copied?'✓ Copied':esc(x.title))+'</div>').join('')+'</div>';}
    if(n.type==='deck'){const it=n.items||[];if(!it.length)return'<div style="border:1px dashed color-mix(in srgb,var(--ink) 20%,transparent);border-radius:12px;padding:16px;text-align:center"><div style="font-size:11.5px;font-weight:600">'+esc(n.emptyTitle||'Drop files or press ⌘C')+'</div></div>';const idx=Math.max(0,Math.min(it.length-1,n.activeIndex||0)),x=it[idx];return'<div onclick="send(\'/action\',{actionId:\''+(n.actionId||'')+'\',payload:{index:'+idx+'}})" style="padding:18px;border-radius:12px;background:color-mix(in srgb,var(--ink) 6%,transparent);text-align:center;font-size:11.5px;cursor:pointer">'+esc(x.title)+' ('+(idx+1)+'/'+it.length+')</div>';}
    if(n.type==='hover_row'){const hasTap=Boolean(n.tapActionId||n.detail);const det=n.detail?'<div style="border-top:1px solid color-mix(in srgb,var(--ink) 8%,transparent);margin-top:6px;padding-top:6px;padding-left:28px">'+renderNode(n.detail)+'</div>':'';const cm=(n.contextMenu&&n.contextMenu.length)?' title="Right-click options: '+esc(n.contextMenu.map(m=>m.label).join(', '))+'"':'';return'<div'+cm+' style="display:flex;flex-direction:column;padding:5px 8px;border-radius:11px;width:100%;background:'+(n.detail?'color-mix(in srgb,var(--ink) 6.8%,transparent)':'transparent')+';cursor:'+(hasTap?'pointer':'default')+'"><div style="display:flex;align-items:center;gap:'+(n.spacing||10)+'px;width:100%">'+(n.content||[]).map(renderNode).join('')+'<div style="flex:1"></div>'+(n.trailing?renderNode(n.trailing):'')+'<div style="display:flex;align-items:center;gap:6px">'+(n.actions||[]).map(renderNode).join('')+'</div></div>'+det+'</div>';}
    if(n.type==='button'){const items=n.menuItems||[];if(items.length){return'<span style="display:inline-flex;gap:4px;align-items:center">'+items.map(m=>'<button onclick="send(\'/action\',{actionId:\''+m.actionId+'\',payload:'+esc(JSON.stringify(m.payload||{}))+'})" style="border-radius:999px;font-size:10.5px;padding:3px 8px;background:'+(m.destructive?'color-mix(in srgb,var(--red) 16%,transparent)':'color-mix(in srgb,var(--ink) 10%,transparent)')+';color:'+(m.destructive?'var(--red)':'var(--ink)')+'">'+esc(m.label)+'</button>').join('')+'</span>';}const act="send('/action',{actionId:'"+n.actionId+"',payload:"+esc(JSON.stringify(n.payload||{}))+"})";const dis=n.disabled?'disabled':'';if(n.style==='check'||(n.style&&n.style.startsWith('check_'))){const on=n.active??n.style.startsWith('check_on_'),ck=n.color||n.style.replace(/^check_(on|off)_/,''),c=colors[ck]||'var(--green)',sz=n.size==='xs'||n.label==='sm'?20:n.size==='sm'||n.label==='md'?22:28;return'<button '+dis+' onclick="'+act+'" style="width:'+sz+'px;height:'+sz+'px;border-radius:8px;padding:0;background:'+(on?c:soft(c))+';color:var(--on);font-weight:700">'+(on?'✓':'')+'</button>';}const isOn=n.active??(n.style==='chip_active'||n.label==='active');const bg=n.style==='destructive'?'color-mix(in srgb,var(--red) 16%,transparent)':(n.style==='primary'||(n.style==='chip'&&isOn)||n.style==='chip_active')?'var(--ink)':n.style==='orb_amber_solid'?'var(--gauge-amber)':(n.style==='icon_halo'&&isOn)?'color-mix(in srgb,var(--ink) 16%,transparent)':'color-mix(in srgb,var(--ink) 10%,transparent)';const fg=n.style==='destructive'?'var(--red)':(n.style==='primary'||(n.style==='chip'&&isOn)||n.style==='chip_active'||n.style==='orb_amber_solid')?'var(--on)':'var(--ink)';return'<button '+dis+' onclick="'+act+'" style="border-radius:999px;background:'+bg+';color:'+fg+';opacity:'+(n.disabled?.35:1)+'">'+esc(n.label||n.icon||'•')+'</button>';}
    return'';
  }
  // Black is what people start with. The other three are examples of what a style can do, not real styles.
  const styles={
    Black:{card:'#040406',ink:'#f5f5f7',secondary:'rgba(255,255,255,.72)',muted:'rgba(255,255,255,.45)',on:'#050608',green:'#30d158',amber:'#ff9f0a',blue:'#5ac8fa',purple:'#bf5af2',red:'#ff453a'},
    Light:{card:'#f2f2f2',ink:'#1a1a1a',secondary:'#5c5c5c',muted:'#5c5c5c',on:'#f2f2f2',accent:'#0a5bd0',green:'#156b30',amber:'#7d4e00',blue:'#0a5bd0',purple:'#7a2fa8',red:'#b3261e'},
    Color:{card:'#6b1f3a',ink:'#ffffff',secondary:'#f0d3dc',muted:'#f0d3dc',on:'#6b1f3a',accent:'#ffffff',green:'#9df0b8',amber:'#ffdca0',blue:'#c4e2ff',purple:'#eed6ff',red:'#ffcfc9'},
    'One ink':{card:'#d9d4c7',ink:'#26221a',secondary:'#4d473b',muted:'#4d473b',on:'#d9d4c7',accent:'#26221a',green:'#26221a',amber:'#26221a',blue:'#26221a',purple:'#26221a',red:'#26221a',mono:true},
  };
  function setStyle(name){
    const s=styles[name];
    for(const id of ['card','exp']){
      const el=document.getElementById(id);
      el.style.background=s.card;el.style.color=s.ink;el.style.fontFamily=s.mono?'ui-monospace,monospace':'';
      for(const k of ['ink','secondary','muted','on','green','amber','blue','purple','red'])el.style.setProperty('--'+k,s[k]);
      el.style.setProperty('--primary',s.ink);
      for(const k of ['primary','secondary','muted','green','amber','blue','purple']){el.style.setProperty('--gauge-'+k,s.accent||(k==='primary'?s.ink:s[k]));el.style.setProperty('--heat-'+k,s.accent?s.ink:(k==='primary'?s.ink:s[k]));}
      el.style.setProperty('--heat-red',s.accent?s.ink:s.red);
    }
    document.getElementById('styleBar').innerHTML='<span style="font-size:11px;color:rgba(255,255,255,.5);align-self:center">Style:</span>'+Object.keys(styles).map(k=>'<button aria-pressed="'+(k===name)+'" onclick="setStyle(\''+k+'\')"'+(k===name?' style="background:#f5f5f7;color:#000"':'')+'>'+k+'</button>').join('');
  }
  async function refresh(){
    if(document.activeElement&&document.activeElement.tagName==='INPUT')return;
    const r=await fetch('/state');const d=await r.json();
    document.getElementById('title').textContent=(d.manifest?.name||'Plugin')+' · Live Simulator';
    document.getElementById('col').innerHTML=d.collapsed?(renderNode(d.collapsed.left)+'<span>●</span>'+renderNode(d.collapsed.right)+(d.collapsed.live?'<span style="opacity:.6;font-size:11px">live</span>':'')+(d.collapsed.summary?'<span style="opacity:.6;font-size:11px">'+esc(d.collapsed.summary)+'</span>':'')):'<span style="opacity:.4;font-size:11px">Idle (returns null)</span>';
    document.getElementById('card').innerHTML=renderNode(d.card);
    document.getElementById('exp').innerHTML=renderNode(d.expanded);
    const ps=d.manifest?.preferences||[];const pb=document.getElementById('prefsBar');
    if(ps.length){pb.style.display='flex';pb.innerHTML='<span style="font-size:11px;color:rgba(255,255,255,.5)">Prefs:</span>'+ps.map(p=>p.type==='select'?'<label style="font-size:11px">'+esc(p.title)+': <select onchange="send(\'/pref\',{key:\''+p.key+'\',value:this.value})">'+(p.options||[]).map(o=>'<option '+(d.preferences?.[p.key]===o?'selected':'')+'>'+esc(o)+'</option>').join('')+'</select></label>':'').join('');}
    document.getElementById('stateBox').textContent=JSON.stringify({state:d.state,logs:d.logs},null,2);
  }
  async function send(url,body){await fetch(url,{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify(body||{})});refresh();}
  setStyle('Black');refresh();setInterval(refresh,1500);
</script></body></html>`;

export function startSimulatorServer(dir, manifest, port = 41925) {
  let runtime = loadPluginSandbox(dir, manifest);

  const reload = () => {
    try {
      const freshManifest = JSON.parse(fs.readFileSync(path.join(dir, "manifest.json"), "utf8"));
      runtime = loadPluginSandbox(dir, freshManifest);
    } catch (err) {
      console.error("Simulator reload error:", err.message);
    }
  };

  const server = http.createServer((req, res) => {
    if (req.method === "GET" && req.url === "/") {
      res.writeHead(200, { "content-type": "text/html; charset=utf-8" });
      res.end(SIMULATOR_HTML);
      return;
    }
    if (req.method === "GET" && req.url === "/state") {
      res.writeHead(200, { "content-type": "application/json" });
      res.end(JSON.stringify(runtime.snapshot()));
      return;
    }
    if (req.method === "POST") {
      let body = "";
      req.on("data", (chunk) => { body += chunk; });
      req.on("end", () => {
        try {
          const parsed = body ? JSON.parse(body) : {};
          if (req.url === "/action") runtime.action(parsed.actionId, parsed.payload);
          else if (req.url === "/event") runtime.event(parsed.name, parsed.payload);
          else if (req.url === "/tick") runtime.tick();
          else if (req.url === "/pref") runtime.setPref(parsed.key, parsed.value);
        } catch (err) {
          console.error("Simulator action error:", err.message);
        }
        res.writeHead(200, { "content-type": "application/json" });
        res.end(JSON.stringify(runtime.snapshot()));
      });
      return;
    }
    res.writeHead(404);
    res.end("Not found");
  });

  server.listen(port, "127.0.0.1", () => {
    console.log(`Interactive Browser Simulator → http://127.0.0.1:${port}`);
  });

  return { server, reload };
}
