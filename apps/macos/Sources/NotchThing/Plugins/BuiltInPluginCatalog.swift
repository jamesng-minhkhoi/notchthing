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
    {"id":"com.notchthing.focus-timer","name":"Focus Timer","shortName":"Focus","icon":"timer","version":"1.0.0","minHostVersion":"2.0.0","author":"notchthing","repository":"https://github.com/jamesng-minhkhoi/notchthing","description":"NotchOwl-style Pomodoro countdown beside the closed notch.","entry":"plugin.js","permissions":["notifications","mcp"],"dropTypes":[],"collapsed":{"supportsLeftSlot":true,"supportsRightSlot":true,"defaultPriority":70},"mcpTools":[{"name":"start_timer","description":"Start a focus countdown in the notch"}]}
    """

    private static let focusJS = """
    function fmt(s){var c=Math.max(0,Math.floor(s));var m=Math.floor(c/60);var r=c%60;return m+":"+(r<10?"0"+r:r);}
    definePlugin({
      initialState:{remainingSec:1500,totalSec:1500,running:false,label:"Deep Work"},
      renderCollapsed:function(s){if(!s.running)return null;return{left:ui.icon("timer",{color:"amber",size:13}),right:ui.text(fmt(s.remainingSec),{size:"xs",mono:true,color:"amber"}),priority:70};},
      renderExpanded:function(s){var pct=s.totalSec>0?1-(s.remainingSec/s.totalSec):0;return ui.vstack({align:"leading",spacing:8},[ui.hstack({align:"center",spacing:12},[ui.vstack({align:"leading",spacing:2},[ui.text(s.label,{size:"xs",color:"amber",weight:"medium"}),ui.text(fmt(s.remainingSec),{size:"xl",mono:true,weight:"medium",color:"primary"})]),ui.spacer(),ui.button({label:"+5m",style:"subtle",actionId:"add_5m"}),ui.button({label:s.running?"Pause":"Start",style:"primary",actionId:"toggle"})]),ui.progress(pct,{color:"amber"}),ui.hstack({align:"center",spacing:6},[ui.button({label:"15m",style:"ghost",actionId:"preset_15"}),ui.button({label:"25m",style:"ghost",actionId:"preset_25"}),ui.button({label:"45m",style:"ghost",actionId:"preset_45"}),ui.spacer(),ui.text("Focus presets",{size:"xs",color:"muted"})])]);},
      onTick:function(ctx){if(!ctx.state.running)return;if(ctx.state.remainingSec<=1){ctx.setState({remainingSec:0,running:false});ctx.notify("Focus Complete",ctx.state.label+" finished.");}else{ctx.setState({remainingSec:ctx.state.remainingSec-1});}},
      onAction:function(id,_p,ctx){if(id==="toggle")ctx.setState({running:!ctx.state.running});if(id==="add_5m")ctx.setState({remainingSec:ctx.state.remainingSec+300,totalSec:Math.max(ctx.state.totalSec||1500,ctx.state.remainingSec+300)});if(id==="preset_15")ctx.setState({remainingSec:900,totalSec:900,running:false});if(id==="preset_25")ctx.setState({remainingSec:1500,totalSec:1500,running:false});if(id==="preset_45")ctx.setState({remainingSec:2700,totalSec:2700,running:false});},
      onMCP:function(t,a,ctx){if(t==="start_timer"){var sec=Math.max(60,Math.round(Number(a.minutes||25)*60));ctx.setState({remainingSec:sec,totalSec:sec,label:a.label?String(a.label):"Focus",running:true});return{ok:true};}}
    });
    """

    private static let agentManifest = """
    {"id":"com.notchthing.agent-monitor","name":"AI Agent Monitor","shortName":"Agents","icon":"sparkles","version":"2.0.0","minHostVersion":"2.1.0","author":"notchthing","repository":"https://github.com/jamesng-minhkhoi/notchthing","description":"Auto-detects multiple running AI coding agents and merges live Local MCP progress.","entry":"plugin.js","permissions":["mcp","notifications","processes"],"processMatch":["antigravity","claude","codex","opencode","aider"],"dropTypes":[],"preferences":[{"key":"watchedProcesses","title":"Watched Process Patterns","description":"Comma-separated binary or CLI names to auto-detect","type":"text","defaultValue":"antigravity, claude, codex, opencode, aider"},{"key":"showCpu","title":"Show CPU Activity","type":"toggle","defaultValue":true}],"collapsed":{"supportsLeftSlot":true,"supportsRightSlot":true,"defaultPriority":90},"mcpTools":[{"name":"update_status","description":"Push AI agent or build progress to the notch"}]}
    """

    private static let agentJS = """
    function lblP(p){var h=((p.name||"")+" "+(p.command||"")).toLowerCase();if(h.indexOf("antigravity")!==-1)return{name:"Antigravity",color:"blue"};if(h.indexOf("claude")!==-1)return{name:"Claude Code",color:"amber"};if(h.indexOf("codex")!==-1)return{name:"Codex CLI",color:"green"};if(h.indexOf("opencode")!==-1)return{name:"OpenCode",color:"purple"};return{name:p.name||"Agent",color:"blue"};}
    definePlugin({
      initialState:{detected:[],mcpSessions:[],showCpu:true},
      onMount:function(ctx){var pr=ctx.preferences||{};ctx.setState({showCpu:pr.showCpu!==false});},
      onEvent:function(n,p,ctx){if(n!=="processes"||!Array.isArray(p))return;var pr=ctx.preferences||{};var m=p.slice(0,6).map(function(x){var i=lblP(x);var c=Math.round(Number(x.cpu||0));return{id:"pid-"+x.pid,agent:i.name,color:i.color,workspace:x.cwd||x.name||"Local",cpu:c,working:c>=2};});ctx.setState({detected:m,showCpu:pr.showCpu!==false});},
      renderCollapsed:function(s){var mcp=s.mcpSessions||[];var det=s.detected||[];var need=mcp.find(function(x){return x.needsInput&&!x.done;});if(need)return{left:ui.badge(need.agent,{color:"amber",pulse:true}),right:ui.text("Needs OK",{size:"xs",mono:true,color:"amber"}),priority:95,accentColor:"amber"};var act=mcp.find(function(x){return x.active;});if(act){var c=act.done?"green":"purple";return{left:ui.badge(act.agent,{color:c,pulse:!act.done}),right:ui.text(act.done?"Done":Math.round(act.progress*100)+"%",{size:"xs",mono:true,color:c}),priority:90,accentColor:c};}if(!det.length)return null;var w=det.filter(function(d){return d.working;}).length;var l=det.length===1?det[0].agent:det.length+" AIs";return{left:ui.badge(l,{color:w>0?"blue":"green",pulse:w>0}),right:ui.text(w>0?"Working":"Ready",{size:"xs",mono:true,color:w>0?"blue":"green"}),priority:80,accentColor:w>0?"blue":"green"};},
      renderExpanded:function(s){var rows=[];var mcp=(s.mcpSessions||[]).filter(function(x){return x.active;});var det=s.detected||[];mcp.forEach(function(x){var c=x.done?"green":(x.needsInput?"amber":"purple");rows.push(ui.vstack({align:"leading",spacing:6},[ui.hstack({align:"center",spacing:8},[ui.badge(x.agent,{color:c,pulse:!x.done}),ui.text(x.message,{size:"xs",color:"primary",lines:1}),ui.spacer(),ui.text(x.done?"Done":(x.needsInput?"Needs OK":Math.round(x.progress*100)+"%"),{size:"xs",mono:true,color:c})]),ui.progress(x.progress,{color:c})]));});det.forEach(function(d){var t=d.workspace+(s.showCpu?" · "+d.cpu+"% CPU":"");rows.push(ui.hstack({align:"center",spacing:8},[ui.badge(d.agent,{color:d.color,pulse:d.working}),ui.text(t,{size:"xs",color:"secondary",lines:1}),ui.spacer(),ui.text(d.working?"Working":"Ready",{size:"xs",mono:true,color:d.working?"blue":"green"})]));});if(!rows.length)return ui.hstack({align:"center",spacing:8},[ui.icon("sparkles",{color:"muted",size:12}),ui.text("No AI agents running · Auto-detect & Local MCP ready",{size:"xs",color:"muted"})]);rows.push(ui.hstack({align:"center",spacing:6},[ui.text((mcp.length+det.length)+" active · Local MCP :41920",{size:"xs",color:"muted",mono:true}),ui.spacer(),mcp.length?ui.button({label:"Clear MCP",style:"ghost",actionId:"clear"}):ui.spacer()]));return ui.vstack({align:"leading",spacing:8},rows);},
      onAction:function(id,_p,ctx){if(id==="clear")ctx.setState({mcpSessions:[]});if(id==="preferences_changed"){var pr=ctx.preferences||{};ctx.setState({showCpu:pr.showCpu!==false});}},
      onMCP:function(t,a,ctx){if(t!=="update_status")return;var ag=a.agent?String(a.agent):"Claude Code";var p=typeof a.progress==="number"?Math.max(0,Math.min(1,a.progress)):0.5;var d=Boolean(a.done)||p>=1;var ni=Boolean(a.needsInput)&&!d;var msg=String(a.message||"Working...");var prev=(ctx.state.mcpSessions||[]).filter(function(x){return x.agent!==ag;});ctx.setState({mcpSessions:[{active:true,agent:ag,message:msg,progress:p,done:d,needsInput:ni}].concat(prev)});if(d)ctx.notify(ag+" Finished",msg);if(ni)ctx.notify(ag+" Needs Approval",msg);return{ok:true,done:d,needsInput:ni};}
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
