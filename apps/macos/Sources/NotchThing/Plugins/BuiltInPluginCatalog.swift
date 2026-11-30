import Foundation

public struct RegistryEntry: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let shortName: String?
    public let author: String
    public let official: Bool?
    public let builtIn: Bool?
    public let description: String
    public let repo: String
    public let path: String?
    public let latestVersion: String
    public let minHostVersion: String
    public let permissions: [PluginPermission]
    public let dropTypes: [DropType]?
    public let downloadUrl: String?
    public let sha256: String?

    public init(
        id: String,
        name: String,
        shortName: String?,
        author: String,
        official: Bool?,
        builtIn: Bool?,
        description: String,
        repo: String,
        path: String?,
        latestVersion: String,
        minHostVersion: String,
        permissions: [PluginPermission],
        dropTypes: [DropType]?,
        downloadUrl: String? = nil,
        sha256: String? = nil
    ) {
        self.id = id
        self.name = name
        self.shortName = shortName
        self.author = author
        self.official = official
        self.builtIn = builtIn
        self.description = description
        self.repo = repo
        self.path = path
        self.latestVersion = latestVersion
        self.minHostVersion = minHostVersion
        self.permissions = permissions
        self.dropTypes = dropTypes
        self.downloadUrl = downloadUrl
        self.sha256 = sha256
    }
}

public struct RegistryResponse: Codable, Sendable {
    public let schemaVersion: Int
    public let updatedAt: String
    public let plugins: [RegistryEntry]
}

public enum BuiltInPluginCatalog {
    public static let registryURL = URL(
        string: "https://raw.githubusercontent.com/jamesng-minhkhoi/notchthing-registry/main/registry.json"
    )

    public static func fetchRegistry() async -> [RegistryEntry] {
        guard let url = registryURL else { return fallbackEntries }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(RegistryResponse.self, from: data)
            return decoded.plugins
        } catch {
            return fallbackEntries
        }
    }

    public static let fallbackEntries: [RegistryEntry] = [
        RegistryEntry(
            id: "com.notchthing.music",
            name: "Music Stash",
            shortName: "Music",
            author: "notchthing",
            official: true,
            builtIn: false,
            description: "Drop YouTube, Spotify, SoundCloud links or local audio straight into your notch.",
            repo: "jamesng-minhkhoi/notchthing",
            path: nil,
            latestVersion: "1.0.0",
            minHostVersion: "2.0.0",
            permissions: [.files],
            dropTypes: [.url, .audio]
        ),
        RegistryEntry(
            id: "com.notchthing.focus-timer",
            name: "Focus Timer",
            shortName: "Focus",
            author: "notchthing",
            official: true,
            builtIn: false,
            description: "NotchOwl-style Pomodoro countdown beside the closed notch with quick +5m and pause controls.",
            repo: "jamesng-minhkhoi/notchthing",
            path: "plugins/focus-timer",
            latestVersion: "1.0.0",
            minHostVersion: "2.0.0",
            permissions: [.notifications, .mcp],
            dropTypes: []
        ),
        RegistryEntry(
            id: "com.notchthing.agent-monitor",
            name: "AI Agent Monitor",
            shortName: "Agent",
            author: "notchthing",
            official: true,
            builtIn: false,
            description: "Live progress and completion alerts pushed via Local MCP from Claude Code, Codex, or CI.",
            repo: "jamesng-minhkhoi/notchthing",
            path: "plugins/agent-monitor",
            latestVersion: "2.0.0",
            minHostVersion: "2.1.0",
            permissions: [.mcp, .notifications, .processes],
            dropTypes: []
        ),
        RegistryEntry(
            id: "com.notchthing.file-shelf",
            name: "File Shelf",
            shortName: "Shelf",
            author: "notchthing",
            official: true,
            builtIn: false,
            description: "Drag files, PDFs, or images into the notch to stash temporarily and drag out anywhere.",
            repo: "jamesng-minhkhoi/notchthing",
            path: "plugins/file-shelf",
            latestVersion: "1.0.0",
            minHostVersion: "2.0.0",
            permissions: [.files],
            dropTypes: [.file, .image]
        ),
        RegistryEntry(
            id: "com.notchthing.quick-notes",
            name: "Quick Notes",
            shortName: "Notes",
            author: "notchthing",
            official: true,
            builtIn: false,
            description: "Instant persistent scratchpad in your notch — jot down ideas, copy to clipboard, and never lose a thought.",
            repo: "jamesng-minhkhoi/notchthing",
            path: "plugins/quick-notes",
            latestVersion: "1.0.0",
            minHostVersion: "2.1.0",
            permissions: [.clipboard],
            dropTypes: [.text]
        ),
        RegistryEntry(
            id: "com.notchthing.world-clock",
            name: "World Clock",
            shortName: "Clock",
            author: "notchthing",
            official: true,
            builtIn: false,
            description: "Glanceable time zones for remote teams — customize cities and 24-hour format in Settings.",
            repo: "jamesng-minhkhoi/notchthing",
            path: "plugins/world-clock",
            latestVersion: "1.0.0",
            minHostVersion: "2.1.0",
            permissions: [],
            dropTypes: []
        )
    ]

    /// Seeds bundled reference SDK plugins into Application Support if missing so `.app` works standalone.
    public static func ensureBundledPluginsInstalled(in pluginsRoot: URL) {
        try? FileManager.default.createDirectory(at: pluginsRoot, withIntermediateDirectories: true)
        for (folder, manifest, script) in bundledSources {
            let dir = pluginsRoot.appendingPathComponent(folder)
            let manifestURL = dir.appendingPathComponent("manifest.json")
            let scriptURL = dir.appendingPathComponent("plugin.js")
            let needsWrite: Bool
            if !FileManager.default.fileExists(atPath: manifestURL.path) {
                needsWrite = true
            } else if let diskData = try? Data(contentsOf: manifestURL),
                      let diskManifest = try? JSONDecoder().decode(PluginManifest.self, from: diskData),
                      let bundledData = manifest.data(using: .utf8),
                      let bundledManifest = try? JSONDecoder().decode(PluginManifest.self, from: bundledData) {
                needsWrite = PluginInstallerService.isNewerVersion(bundledManifest.version, than: diskManifest.version)
            } else {
                needsWrite = false
            }
            guard needsWrite else { continue }
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try? manifest.write(to: manifestURL, atomically: true, encoding: .utf8)
            try? script.write(to: scriptURL, atomically: true, encoding: .utf8)
        }
    }

    private static let bundledSources: [(String, String, String)] = [
        ("com.notchthing.focus-timer", focusManifest, focusJS),
        ("com.notchthing.agent-monitor", agentManifest, agentJS),
        ("com.notchthing.file-shelf", shelfManifest, shelfJS),
        ("com.notchthing.quick-notes", notesManifest, notesJS),
        ("com.notchthing.world-clock", clockManifest, clockJS)
    ]

    private static let focusManifest = """
    {"id":"com.notchthing.focus-timer","name":"Focus Timer","shortName":"Focus","icon":"timer","version":"2.0.0","minHostVersion":"2.3.0","author":"notchthing","repository":"https://github.com/jamesng-minhkhoi/notchthing","description":"Apple-style circular countdown ring beside the closed notch with sleep auto-pause.","entry":"plugin.js","permissions":["notifications","mcp"],"dropTypes":[],"collapsed":{"supportsLeftSlot":true,"supportsRightSlot":true,"defaultPriority":70},"mcpTools":[{"name":"start_timer","description":"Start a focus countdown in the notch"}]}
    """

    private static let focusJS = """
    function fmt(s){var c=Math.max(0,Math.floor(s));var m=Math.floor(c/60);var r=c%60;return m+":"+(r<10?"0"+r:r);}
    function eta(s){var d=new Date(Date.now()+Math.max(0,Math.floor(s))*1000);var h=d.getHours(),m=d.getMinutes();return (h<10?"0"+h:h)+":"+(m<10?"0"+m:m);}
    definePlugin({
      initialState:{remainingSec:1500,totalSec:1500,running:false,label:"Deep Work"},
      renderCollapsed:function(s){if(!s.running)return null;return{left:ui.icon("timer",{color:"amber",size:13}),right:ui.text(fmt(s.remainingSec),{size:"xs",mono:true,color:"amber"}),priority:70,accentColor:"amber"};},
      renderCard:function(s){var pct=s.totalSec>0?Math.max(0,Math.min(1,s.remainingSec/s.totalSec)):1;return ui.vstack({align:"center",spacing:10},[ui.ring(pct,{label:fmt(s.remainingSec),color:"amber",size:68}),ui.hstack({align:"center",spacing:6},[ui.button({label:"+5m",style:"subtle",actionId:"add_5m"}),ui.button({label:s.running?"Pause":"Start",style:"primary",actionId:"toggle"})])]);},
      renderExpanded:function(s){var pct=s.totalSec>0?Math.max(0,Math.min(1,s.remainingSec/s.totalSec)):1;var tm=Math.round((s.totalSec||1500)/60);return ui.vstack({align:"leading",spacing:12},[ui.hstack({align:"center",spacing:12},[ui.vstack({align:"leading",spacing:2},[ui.badge(s.label||"Deep Work",{color:"amber",pulse:s.running}),ui.text(fmt(s.remainingSec),{size:"hero",color:"primary"}),ui.text((s.running?"Running · Ends at ":"Ends at ")+eta(s.remainingSec),{size:"xs",color:"amber"})]),ui.spacer(),ui.hstack({align:"center",spacing:8},[ui.button({label:"+5",style:"orb",actionId:"add_5m"}),ui.button({label:"",icon:"arrow.counterclockwise",style:"orb",actionId:"reset"}),ui.button({label:"",icon:s.running?"pause.fill":"play.fill",style:s.running?"orb_amber_solid":"orb_amber",actionId:"toggle"})])]),ui.vstack({align:"leading",spacing:4},[ui.ruler(pct,{ticks:41,color:"amber"}),ui.hstack({align:"center",spacing:0},[ui.button({label:"15m",style:tm===15?"text_active":"text_muted",actionId:"preset_15"}),ui.spacer(),ui.button({label:"25m",style:tm===25?"text_active":"text_muted",actionId:"preset_25"}),ui.spacer(),ui.button({label:"45m",style:tm===45?"text_active":"text_muted",actionId:"preset_45"}),ui.spacer(),ui.button({label:"60m",style:tm===60?"text_active":"text_muted",actionId:"preset_60"})])])]);},
      onTick:function(ctx){if(!ctx.state.running)return;if(ctx.state.remainingSec<=1){ctx.setState({remainingSec:0,running:false});ctx.notify("Focus Complete",ctx.state.label+" finished.");}else{ctx.setState({remainingSec:ctx.state.remainingSec-1});}},
      onEvent:function(n,_p,ctx){if(n==="system:sleep"&&ctx.state.running)ctx.setState({running:false});},
      onAction:function(id,_p,ctx){if(id==="toggle")ctx.setState({running:!ctx.state.running});if(id==="add_5m"){var nx=ctx.state.remainingSec+300;ctx.setState({remainingSec:nx,totalSec:Math.max(ctx.state.totalSec||1500,nx)});}if(id==="reset")ctx.setState({remainingSec:ctx.state.totalSec||1500,running:false});if(id==="preset_15")ctx.setState({remainingSec:900,totalSec:900,running:false,label:"Quick Sprint"});if(id==="preset_25")ctx.setState({remainingSec:1500,totalSec:1500,running:false,label:"Deep Work"});if(id==="preset_45")ctx.setState({remainingSec:2700,totalSec:2700,running:false,label:"Flow State"});if(id==="preset_60")ctx.setState({remainingSec:3600,totalSec:3600,running:false,label:"Hour Block"});},
      onMCP:function(t,a,ctx){if(t==="start_timer"){var sec=Math.max(60,Math.round(Number(a.minutes||25)*60));ctx.setState({remainingSec:sec,totalSec:sec,label:a.label?String(a.label):"Focus",running:true});return{ok:true};}}
    });
    """

    private static let agentManifest = """
    {"id":"com.notchthing.agent-monitor","name":"AI Agent Monitor","shortName":"Agents","icon":"sparkles","version":"2.2.0","minHostVersion":"2.1.0","author":"notchthing","repository":"https://github.com/jamesng-minhkhoi/notchthing","description":"Auto-detects Antigravity, Claude Code, Codex, OpenCode & Pi with monochrome marks, live status & account usage.","entry":"plugin.js","permissions":["mcp","notifications","processes"],"processMatch":["antigravity","claude","codex","opencode","pi","aider"],"dropTypes":[],"preferences":[{"key":"visualStyle","title":"Visual Style","description":"Choose Frosted Tiles, Obsidian, or Swiss Hairline","type":"select","defaultValue":"Frosted Tiles","options":["Frosted Tiles","Obsidian","Swiss Hairline"]},{"key":"watchedProcesses","title":"Watched Process Patterns","description":"Comma-separated binary or CLI names to auto-detect","type":"text","defaultValue":"antigravity, claude, codex, opencode, pi, aider"},{"key":"showCpu","title":"Show CPU Activity","type":"toggle","defaultValue":true}],"collapsed":{"supportsLeftSlot":true,"supportsRightSlot":true,"defaultPriority":90},"mcpTools":[{"name":"update_status","description":"Push AI agent or build progress to the notch"},{"name":"update_usage","description":"Push AI account usage, email, plan & quota percentage to the notch"}]}
    """

    private static let agentJS = """
    function brN(r){var h=String(r||"").toLowerCase();if(h.indexOf("antigravity")!==-1)return{name:"Antigravity",brand:"antigravity",color:"blue"};if(h.indexOf("claude")!==-1)return{name:"Claude Code",brand:"claude",color:"amber"};if(h.indexOf("codex")!==-1)return{name:"Codex",brand:"codex",color:"green"};if(h.indexOf("opencode")!==-1)return{name:"OpenCode",brand:"opencode",color:"purple"};if(h==="pi"||h.indexOf("/pi")!==-1||h.indexOf(" pi")!==-1)return{name:"Pi",brand:"pi",color:"green"};return{name:String(r||"Agent"),brand:"generic",color:"blue"};}
    function bTok(b,st){return(st==="Frosted Tiles"?"brand:tile:":"brand:")+b;}
    function sTok(k,st){if(k==="needs_input")return"status:sonar";if(k==="working")return st==="Swiss Hairline"?"status:dots":"status:orbit";return st==="Frosted Tiles"?"status:check":"status:check_muted";}
    function mUse(s){var by={},ord=[];(s.usageAccounts||[]).forEach(function(u){var k=u.brand||u.id;by[k]=u;ord.push(k);});(s.mcpUsage||[]).forEach(function(u){var k=u.brand||u.id;if(!by[k])ord.push(k);by[k]=Object.assign({},by[k]||{},u);});return ord.map(function(k){return by[k];});}
    function emB(s,b){var f=mUse(s).find(function(u){return u.brand===b&&u.email;});return f?f.email:null;}
    function mkRows(s,cmp){var st=s.visualStyle||"Frosted Tiles";var mcp=(s.mcpSessions||[]).filter(function(x){return x.active;});var det=s.detected||[];var rows=[];mcp.forEach(function(x){var i=brN(x.agent);var k=x.done?"ready":(x.needsInput?"needs_input":"working");var dm=k==="ready"&&st!=="Frosted Tiles";var em=emB(s,i.brand);var lbl=cmp?ui.text(i.name,{size:"xs",weight:"medium",color:dm?"muted":"primary",lines:1}):ui.vstack({align:"leading",spacing:1},[ui.hstack({align:"center",spacing:6},[ui.text(i.name,{size:"xs",weight:"semibold",color:dm?"muted":"primary",lines:1}),ui.text(x.message||"",{size:"xs",color:"muted",lines:1})]),em?ui.text(em,{size:"xs",color:"muted",lines:1}):ui.spacer(0)]);rows.push(ui.hstack({align:"center",spacing:cmp?7:9},[ui.icon(bTok(i.brand,st),{color:dm?"muted":"primary",size:12}),lbl,ui.spacer(),ui.icon(sTok(k,st),{size:13})]));});det.forEach(function(d){var b=d.brand||brN(d.agent).brand;var k=d.working?"working":"ready";var dm=k==="ready"&&st!=="Frosted Tiles";var em=emB(s,b);var t=d.workspace+(s.showCpu&&d.cpu>0?" · "+d.cpu+"%":"");var lbl=cmp?ui.text(d.agent,{size:"xs",weight:"medium",color:dm?"muted":"primary",lines:1}):ui.vstack({align:"leading",spacing:1},[ui.hstack({align:"center",spacing:6},[ui.text(d.agent,{size:"xs",weight:"semibold",color:dm?"muted":"primary",lines:1}),ui.text(t,{size:"xs",color:"muted",lines:1})]),em?ui.text(em,{size:"xs",color:"muted",lines:1}):ui.spacer(0)]);rows.push(ui.hstack({align:"center",spacing:cmp?7:9},[ui.icon(bTok(b,st),{color:dm?"muted":"primary",size:12}),lbl,ui.spacer(),ui.icon(sTok(k,st),{size:13})]));});return rows;}
    function uRows(s){var st=s.visualStyle||"Frosted Tiles";var acc=mUse(s);if(!acc.length)return[ui.hstack({align:"center",spacing:8},[ui.icon("sparkles",{color:"muted",size:12}),ui.text("No AI accounts detected yet · Click Refresh",{size:"xs",color:"muted"})])];return acc.map(function(a){var pct=Math.max(0,Math.min(100,Math.round(Number(a.percentUsed||0))));var col=pct>=90?"red":(pct>=75?"amber":"primary");return ui.vstack({align:"leading",spacing:5},[ui.hstack({align:"center",spacing:8},[ui.icon(bTok(a.brand||"generic",st),{color:"primary",size:12}),ui.vstack({align:"leading",spacing:1},[ui.hstack({align:"center",spacing:5},[ui.text(a.agent||"Assistant",{size:"xs",weight:"semibold",color:"primary",lines:1}),a.plan?ui.text("· "+a.plan,{size:"xs",color:"muted",lines:1}):ui.spacer(0)]),ui.text(a.email||"Local account",{size:"xs",color:"muted",lines:1})]),ui.spacer(),ui.text(a.detail||"",{size:"xs",color:"muted",lines:1}),ui.text(pct+"%",{size:"xs",weight:"semibold",mono:true,color:col})]),ui.progress(pct/100,{color:col})]);});}
    definePlugin({
      initialState:{detected:[],mcpSessions:[],usageAccounts:[],mcpUsage:[],viewMode:"live",showCpu:true,visualStyle:"Frosted Tiles"},
      onMount:function(ctx){var pr=ctx.preferences||{};ctx.setState({showCpu:pr.showCpu!==false,visualStyle:pr.visualStyle?String(pr.visualStyle):"Frosted Tiles"});},
      onEvent:function(n,p,ctx){if(n==="usage"&&Array.isArray(p)){ctx.setState({usageAccounts:p});return;}if(n!=="processes"||!Array.isArray(p))return;var pr=ctx.preferences||{};var m=p.slice(0,6).map(function(x){var i=brN((x.name||"")+" "+(x.command||""));var c=Math.round(Number(x.cpu||0));return{id:"pid-"+x.pid,agent:i.name,brand:i.brand,color:i.color,workspace:x.cwd||x.name||"Local",cpu:c,working:c>=2};});ctx.setState({detected:m,showCpu:pr.showCpu!==false,visualStyle:pr.visualStyle?String(pr.visualStyle):"Frosted Tiles"});},
      renderCollapsed:function(s){var mcp=s.mcpSessions||[];var det=s.detected||[];var need=mcp.find(function(x){return x.needsInput&&!x.done;});if(need)return{left:ui.badge(need.agent,{color:"amber",pulse:true}),right:ui.icon("status:sonar",{size:13}),priority:95,accentColor:"amber"};var act=mcp.find(function(x){return x.active;});if(act){var c=act.done?"green":"purple";return{left:ui.badge(act.agent,{color:c,pulse:!act.done}),right:ui.icon(act.done?"status:check":"status:orbit",{size:13}),priority:90,accentColor:c};}if(!det.length)return null;var w=det.filter(function(d){return d.working;}).length;var l=det.length===1?det[0].agent:det.length+" AIs";return{left:ui.badge(l,{color:w>0?"blue":"green",pulse:w>0}),right:ui.icon(w>0?"status:orbit":"status:check",{size:13}),priority:80,accentColor:w>0?"blue":"green"};},
      renderCard:function(s){var r=mkRows(s,true);if(!r.length)return ui.hstack({align:"center",spacing:6},[ui.icon("sparkles",{color:"muted",size:11}),ui.text("No agents active",{size:"xs",color:"muted"})]);return ui.vstack({align:"leading",spacing:7},r);},
      renderExpanded:function(s){var isU=s.viewMode==="usage";var lr=mkRows(s,false);var hdr=ui.hstack({align:"center",spacing:6},[ui.button({label:lr.length?"Live ("+lr.length+")":"Live",style:isU?"subtle":"primary",actionId:"tab_live"}),ui.button({label:"Usage",style:isU?"primary":"subtle",actionId:"tab_usage"}),ui.spacer(),ui.button({label:"Refresh",icon:"arrow.clockwise",style:"ghost",actionId:"refresh_usage"})]);var body=isU?uRows(s):(lr.length?lr:[ui.hstack({align:"center",spacing:8},[ui.icon("sparkles",{color:"muted",size:12}),ui.text("No AI assistants running · Switch to Usage to view accounts",{size:"xs",color:"muted"})])]);return ui.vstack({align:"leading",spacing:10},[hdr].concat(body));},
      onAction:function(id,_p,ctx){if(id==="tab_live")ctx.setState({viewMode:"live"});else if(id==="tab_usage")ctx.setState({viewMode:"usage"});else if(id==="clear")ctx.setState({mcpSessions:[]});else if(id==="preferences_changed"){var pr=ctx.preferences||{};ctx.setState({showCpu:pr.showCpu!==false,visualStyle:pr.visualStyle?String(pr.visualStyle):"Frosted Tiles"});}},
      onMCP:function(t,a,ctx){if(t==="update_usage"){var i=brN(a.agent||"Claude Code");var e={id:i.brand,agent:i.name,brand:i.brand,email:a.email?String(a.email):"",plan:a.plan?String(a.plan):"",percentUsed:typeof a.percentUsed==="number"?Math.max(0,Math.min(100,a.percentUsed)):0,detail:a.detail?String(a.detail):""};var pv=(ctx.state.mcpUsage||[]).filter(function(u){return u.brand!==i.brand;});ctx.setState({mcpUsage:[e].concat(pv)});return{ok:true};}if(t!=="update_status")return;var ag=a.agent?String(a.agent):"Claude Code";var p=typeof a.progress==="number"?Math.max(0,Math.min(1,a.progress)):0.5;var d=Boolean(a.done)||p>=1;var ni=Boolean(a.needsInput)&&!d;var msg=String(a.message||"Working...");var prev=(ctx.state.mcpSessions||[]).filter(function(x){return x.agent!==ag;});ctx.setState({mcpSessions:[{active:true,agent:ag,message:msg,progress:p,done:d,needsInput:ni}].concat(prev)});if(d)ctx.notify(ag+" Finished",msg);if(ni)ctx.notify(ag+" Needs Approval",msg);return{ok:true,done:d,needsInput:ni};}
    });
    """

    private static let shelfManifest = """
    {"id":"com.notchthing.file-shelf","name":"File Shelf","shortName":"Shelf","icon":"tray.and.arrow.down","version":"1.0.0","minHostVersion":"2.0.0","author":"notchthing","repository":"https://github.com/jamesng-minhkhoi/notchthing","description":"Drag files or images into the notch to stash temporarily.","entry":"plugin.js","permissions":["files"],"dropTypes":["drop:file","drop:image"],"collapsed":{"supportsLeftSlot":true,"supportsRightSlot":true,"defaultPriority":50}}
    """

    private static let shelfJS = """
    definePlugin({
      initialState:{files:[]},
      renderCollapsed:function(s){if(!s.files||!s.files.length)return null;return{left:ui.icon("tray.full.fill",{color:"blue",size:12}),right:ui.text(s.files.length+" files",{size:"xs",mono:true,color:"blue"}),priority:50};},
      renderExpanded:function(s){if(!s.files||!s.files.length)return ui.dropzone("Drop any file or image to stash",["drop:file","drop:image"]);var rows=s.files.slice(0,3).map(function(f,i){return ui.hstack({align:"center",spacing:8},[ui.icon("doc.fill",{color:"blue",size:12}),ui.text(f.name,{size:"xs",color:"primary",lines:1}),ui.spacer(),ui.button({label:"Remove",style:"ghost",actionId:"remove_file",payload:{index:i}})]);});rows.push(ui.hstack({align:"center",spacing:8},[ui.text(s.files.length+" stashed",{size:"xs",color:"muted"}),ui.spacer(),ui.button({label:"Clear All",style:"subtle",actionId:"clear_all"})]));return ui.vstack({align:"leading",spacing:6},rows);},
      onDrop:function(p,ctx){var n=p.fileName||p.value.split("/").pop()||"Untitled";ctx.setState({files:[{name:n,path:p.value}].concat(ctx.state.files||[]).slice(0,12)});},
      onAction:function(id,p,ctx){if(id==="clear_all")ctx.setState({files:[]});if(id==="remove_file"&&p&&typeof p.index==="number"){var c=(ctx.state.files||[]).slice();c.splice(p.index,1);ctx.setState({files:c});}}
    });
    """

    private static let notesManifest = """
    {"id":"com.notchthing.quick-notes","name":"Quick Notes","shortName":"Notes","icon":"note.text","version":"1.0.0","minHostVersion":"2.1.0","author":"notchthing","repository":"https://github.com/jamesng-minhkhoi/notchthing","description":"Instant persistent scratchpad in your notch.","entry":"plugin.js","permissions":["clipboard"],"dropTypes":["drop:text"],"preferences":[{"key":"placeholder","title":"Prompt Placeholder","type":"text","defaultValue":"Jot down a quick note..."}],"commands":[{"id":"focus_notes","title":"Open Quick Notes","defaultShortcut":"option+command+n"}]}
    """

    private static let notesJS = """
    definePlugin({
      initialState:{draft:"",notes:[]},
      onMount:function(ctx){var s=ctx.storage.get("notes");if(Array.isArray(s))ctx.setState({notes:s});},
      renderCollapsed:function(s){if(!s.notes||!s.notes.length)return null;return{left:ui.icon("note.text",{color:"amber",size:11}),right:ui.text(s.notes.length+" notes",{size:"xs",mono:true,color:"secondary"}),priority:35};},
      renderExpanded:function(s){var items=(s.notes||[]).slice(0,3);return ui.vstack({spacing:8},[ui.hstack({align:"center",spacing:6},[ui.input({placeholder:"Jot down a quick note...",value:s.draft||"",actionId:"draft_change",submitActionId:"add_note"}),ui.button({label:"Save",style:"primary",actionId:"add_note"})]),items.length===0?ui.text("Notes persist automatically across restarts.",{size:"xs",color:"muted"}):ui.vstack({spacing:4},items.map(function(n,i){return ui.hstack({align:"center",spacing:6},[ui.text(n,{size:"xs",color:"primary",lines:1}),ui.spacer(),ui.button({label:"Copy",style:"ghost",actionId:"copy_note",payload:{index:i}}),ui.button({label:"×",style:"ghost",actionId:"delete_note",payload:{index:i}})]);}))]);},
      onAction:function(id,p,ctx){if(id==="draft_change"&&p&&typeof p.value==="string"){ctx.setState({draft:p.value});return;}if(id==="add_note"){var t=String((p&&p.value)||ctx.state.draft||"").trim();if(!t)return;var n=[t].concat(ctx.state.notes||[]).slice(0,12);ctx.storage.set("notes",n);ctx.setState({notes:n,draft:""});return;}if(id==="copy_note"&&p&&typeof p.index==="number"){var target=(ctx.state.notes||[])[p.index];if(target)ctx.clipboard.writeText(target);return;}if(id==="delete_note"&&p&&typeof p.index==="number"){var next=(ctx.state.notes||[]).filter(function(_,i){return i!==p.index;});ctx.storage.set("notes",next);ctx.setState({notes:next});}},
      onDrop:function(p,ctx){if(p&&p.kind==="drop:text"&&p.value){var n=[String(p.value).trim()].concat(ctx.state.notes||[]).slice(0,12);ctx.storage.set("notes",n);ctx.setState({notes:n});}}
    });
    """

    private static let clockManifest = """
    {"id":"com.notchthing.world-clock","name":"World Clock","shortName":"Clock","icon":"globe","version":"1.0.0","minHostVersion":"2.1.0","author":"notchthing","repository":"https://github.com/jamesng-minhkhoi/notchthing","description":"Glanceable time zones for remote teams.","entry":"plugin.js","permissions":[],"dropTypes":[],"preferences":[{"key":"use24h","title":"Use 24-Hour Clock","type":"toggle","defaultValue":false},{"key":"primaryZone","title":"Primary City","type":"select","defaultValue":"America/New_York","options":["America/New_York","America/Los_Angeles","Europe/London","Asia/Tokyo","Asia/Ho_Chi_Minh"]},{"key":"secondaryZone","title":"Secondary City","type":"select","defaultValue":"Asia/Tokyo","options":["America/New_York","America/Los_Angeles","Europe/London","Asia/Tokyo","Asia/Ho_Chi_Minh"]}]}
    """

    private static let clockJS = """
    function fmtZ(tz,u){try{return new Intl.DateTimeFormat("en-US",{timeZone:tz,hour:"2-digit",minute:"2-digit",hour12:!u}).format(new Date());}catch(e){return"--:--";}}
    function isDayZ(tz){try{var h=Number(new Intl.DateTimeFormat("en-US",{timeZone:tz,hour:"numeric",hour12:false}).format(new Date()));return h>=6&&h<18;}catch(e){return true;}}
    function lblZ(tz){var p=String(tz||"UTC").split("/");return(p[p.length-1]||tz).replace(/_/g," ");}
    function updZ(ctx){var pr=ctx.preferences||{};var z1=pr.primaryZone||"America/New_York";var z2=pr.secondaryZone||"Asia/Tokyo";var u=Boolean(pr.use24h);ctx.setState({minuteKey:String(Math.floor(Date.now()/60000)),primaryLabel:lblZ(z1),primaryTime:fmtZ(z1,u),primaryDay:isDayZ(z1),secondaryLabel:lblZ(z2),secondaryTime:fmtZ(z2,u),secondaryDay:isDayZ(z2)});}
    definePlugin({
      initialState:{minuteKey:"",primaryLabel:"New York",primaryTime:"--:--",primaryDay:true,secondaryLabel:"Tokyo",secondaryTime:"--:--",secondaryDay:false},
      onMount:function(ctx){updZ(ctx);},
      onTick:function(ctx){if(String(Math.floor(Date.now()/60000))!==ctx.state.minuteKey)updZ(ctx);},
      onAction:function(id,_p,ctx){if(id==="preferences_changed")updZ(ctx);},
      renderCollapsed:function(s){return{left:ui.icon("globe",{color:"blue",size:11}),right:ui.text(s.primaryTime||"--:--",{size:"xs",mono:true,color:"secondary"}),priority:25};},
      renderExpanded:function(s){return ui.grid({columns:2,spacing:10},[ui.vstack({spacing:2},[ui.hstack({align:"center",spacing:4},[ui.icon(s.primaryDay?"sun.max.fill":"moon.stars.fill",{color:s.primaryDay?"amber":"blue",size:10}),ui.text(s.primaryLabel||"New York",{size:"xs",color:"muted"})]),ui.text(s.primaryTime||"--:--",{size:"lg",weight:"semibold",mono:true})]),ui.vstack({spacing:2},[ui.hstack({align:"center",spacing:4},[ui.icon(s.secondaryDay?"sun.max.fill":"moon.stars.fill",{color:s.secondaryDay?"amber":"blue",size:10}),ui.text(s.secondaryLabel||"Tokyo",{size:"xs",color:"muted"})]),ui.text(s.secondaryTime||"--:--",{size:"lg",weight:"semibold",mono:true})])]);}
    });
    """
}
