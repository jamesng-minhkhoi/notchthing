import { Pill } from "@/components/ui/Pill";
import { InstallLink } from "@/components/ui/InstallLink";
import type { ParsedSource, RegistryPlugin } from "@/lib/community-plugins";
import { PermissionList, PluginPane, PluginTouchBody } from "./PluginPane";

type RepoPreview = { plugin: RegistryPlugin | null; error: string | null };
type RegistryPreview = { plugins: RegistryPlugin[]; host: string; error: string | null };

export function PluginSourceResults({
  repo,
  repoPreview,
  registry,
  registryPreview,
}: {
  repo: Extract<ParsedSource, { kind: "repo" }> | null;
  repoPreview: RepoPreview | null;
  registry: Extract<ParsedSource, { kind: "registry" }> | null;
  registryPreview: RegistryPreview | null;
}) {
  return <>
    {repo && repoPreview && <div className="m1-grow"><div><section aria-label="Repository preview" className="mt-8 rounded-2xl bg-[var(--panel)] p-5 shadow-[inset_0_0_0_.5px_rgba(236,236,234,.08)] sm:p-6">
      {repoPreview.plugin ? <>
        <div className="mb-5 flex flex-wrap items-start justify-between gap-3">
          <div>
            <h2 className="text-[19px] font-normal text-[var(--ink)]">{repoPreview.plugin.name}</h2>
            <p className="mt-1 text-[13px] text-[var(--muted)]">From {repo.slug} · v{repoPreview.plugin.latestVersion}</p>
          </div>
          <div className="flex flex-wrap items-center justify-end gap-2">
            <Pill href={`https://github.com/${repo.slug}`} variant="soft" className="min-h-8 px-3.5 text-[12px]">Repo</Pill>
            <InstallLink href={repo.deepLink} align="end" />
          </div>
        </div>
        <PermissionList permissions={repoPreview.plugin.permissions} />
      </> : <div className="flex flex-wrap items-center justify-between gap-4">
        <div className="max-w-[560px]">
          <p className="font-mono-tabular text-[13px] text-[var(--muted)]">{repo.slug}</p>
          <p className="mt-2 text-[15px] text-[var(--ink)]">No manifest.json found</p>
          <p className="mt-2 text-[13px] leading-relaxed text-[var(--body)]">{repoPreview.error}</p>
        </div>
        <InstallLink href={repo.deepLink} label="Install via NotchThing" />
      </div>}
    </section></div></div>}

    {registry && registryPreview && <div className="m1-grow"><div><section aria-label="Registry feed preview" className="mt-8 rounded-2xl bg-[var(--panel)] p-5 shadow-[inset_0_0_0_.5px_rgba(236,236,234,.08)] sm:p-6">
      <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
        <div>
          <p className="text-[19px] text-[var(--ink)]">{registry.host}</p>
          <p className="font-mono-tabular mt-1 text-[12px] text-[var(--muted)]">registry.json · {registryPreview.plugins.length} plugins</p>
        </div>
        <Pill href={registry.deepLink} className="min-h-8 px-3 text-[12px]">Add feed in NotchThing</Pill>
      </div>
      {registryPreview.error ? <p className="border-t border-[var(--rule)] py-3 text-sm text-[var(--body)]">{registryPreview.error}</p> : <div className="flex flex-col">
        {registryPreview.plugins.map((plugin) => <div key={plugin.id} className="flex flex-wrap items-center gap-3 border-t border-[var(--rule)] py-3">
          <span className="min-w-0 flex-1 text-[15px] text-[var(--ink)]">{plugin.name}</span>
          <span className="text-[12px] text-[var(--muted)]">{plugin.permissions.length ? `${plugin.permissions.length} permission${plugin.permissions.length === 1 ? "" : "s"}` : "No permissions"}</span>
          <InstallLink href={`notchthing://install?registry=${encodeURIComponent(registry.feedUrl)}&id=${encodeURIComponent(plugin.id)}`} variant="soft" size="sm" align="end" />
        </div>)}
      </div>}
    </section></div></div>}
  </>;
}

export function RegistryPluginPane({ plugin }: { plugin: RegistryPlugin }) {
  return <PluginPane plugin={plugin} />;
}

export function RegistryPluginTouchBody({ plugin }: { plugin: RegistryPlugin }) {
  return <PluginTouchBody plugin={plugin} />;
}
