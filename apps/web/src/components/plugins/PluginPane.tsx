import { InstallLink } from "@/components/ui/InstallLink";
import type { RegistryPlugin } from "@/lib/community-plugins";
import { MiniNotch } from "./PluginGlyphs";

const permissionCopy: Record<string, string> = {
  files: "Open and Quick Look files you drop",
  notifications: "Show banners inside the notch",
  mcp: "Give your agents tools on 127.0.0.1",
  processes: "See when claude, codex or cursor run",
  telemetry: "Read CPU, RAM, network, disk, power & fan telemetry",
  clipboard: "Read what you copy, when you ask",
  notes: "Read and add Apple Notes",
};

const boardDescriptions: Record<string, string> = {
  "com.notchthing.music": "YouTube, Spotify, SoundCloud links or local audio",
  "com.notchthing.focus-timer": "A Pomodoro ring beside the camera",
  "com.notchthing.agent-monitor": "Know when Claude Code, Codex or Cursor needs you",
  "com.notchthing.file-shelf": "Drag-and-drop and clipboard shelf with Quick Look",
  "com.notchthing.quick-notes": "Two-way Apple Notes in your notch",
  "com.notchthing.world-clock": "Your team’s time zones at a glance",
  "com.notchthing.habit-tracker": "Daily check-ins and streaks",
};

export function PermissionList({ permissions, showLabel = true }: { permissions: string[]; showLabel?: boolean }) {
  if (permissions.length === 0) return <p className="text-sm text-[var(--body)]">Needs no permissions.</p>;
  return <div className="flex flex-col">
    {showLabel && <span className="mb-1.5 text-[13px] text-[var(--muted)]">It can</span>}
    {permissions.map((permission) => (
      <div key={permission} className="flex gap-3 border-t-[.5px] border-[var(--rule)] py-2 text-sm">
        <code className="w-[108px] shrink-0 font-mono-tabular text-[12.5px] text-[var(--ink)]">{permission}</code>
        <span className="text-[var(--muted)]">{permissionCopy[permission] ?? permission}</span>
      </div>
    ))}
  </div>;
}

function installHrefFor(plugin: RegistryPlugin) {
  return `notchthing://install/${plugin.id}`;
}

export function PluginPane({ plugin }: { plugin: RegistryPlugin }) {
  return <div className="flex h-full flex-col gap-3.5">
    <div className="flex items-center gap-3">
      <h3 className="min-w-0 flex-1 text-[19px] font-normal text-[var(--ink)]">{plugin.name}</h3>
      <InstallLink href={installHrefFor(plugin)} align="end" />
    </div>
    <MiniNotch id={plugin.id} fallback={plugin.shortName || plugin.name} />
    <p className="m-0 text-[14.5px] leading-[1.55] text-[var(--body)]">{boardDescriptions[plugin.id] ?? plugin.description}</p>
    <PermissionList permissions={plugin.permissions} />
  </div>;
}

/** Touch accordion body: no title and no "It can" header, Install last. */
export function PluginTouchBody({ plugin }: { plugin: RegistryPlugin }) {
  return <div className="flex flex-col gap-3">
    <MiniNotch id={plugin.id} fallback={plugin.shortName || plugin.name} height={72} />
    <p className="m-0 text-[14.5px] text-[var(--body)]">{boardDescriptions[plugin.id] ?? plugin.description}</p>
    <PermissionList permissions={plugin.permissions} showLabel={false} />
    <div><InstallLink href={installHrefFor(plugin)} /></div>
  </div>;
}
