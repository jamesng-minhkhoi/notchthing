import { CopyButton } from "./ui/CopyButton";

export function CodeBlock({ code, filename }: { code: string; filename?: string }) {
  return (
    <div className="overflow-hidden rounded-xl bg-black text-[var(--ink)]">
      <div className="flex items-center justify-between border-b border-[var(--rule)] px-4 py-2 text-xs text-[var(--muted)]">
        <span className="font-mono-tabular">{filename ?? "code"}</span>
        <CopyButton value={code} className="min-h-8 border-0 bg-transparent px-2 text-xs text-[var(--muted)] hover:bg-white/[.08]" />
      </div>
      <pre className="font-mono-tabular m-0 overflow-x-auto p-4 text-xs leading-[1.6]">
        <code>{code}</code>
      </pre>
    </div>
  );
}
