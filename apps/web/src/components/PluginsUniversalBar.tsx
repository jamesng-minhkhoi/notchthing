"use client";

import { useState, type FormEvent } from "react";
import { useRouter } from "next/navigation";
import { ArrowRight, Check, Copy, Link2, Puzzle, X } from "lucide-react";
import { parseCommunitySource } from "@/lib/community-plugins";

interface PluginsUniversalBarProps {
  initialInput?: string;
  hasActiveSource?: boolean;
}

export function PluginsUniversalBar({
  initialInput = "",
  hasActiveSource = false,
}: PluginsUniversalBarProps) {
  const router = useRouter();
  const [value, setValue] = useState(initialInput);
  const [copiedKey, setCopiedKey] = useState<string | null>(null);
  const [showShareTools, setShowShareTools] = useState(false);

  const parsed = parseCommunitySource(value);

  function handleSubmit(e: FormEvent) {
    e.preventDefault();
    if (!parsed) return;
    if (parsed.kind === "zip") {
      window.location.href = parsed.deepLink;
      return;
    }
    router.push(parsed.sharePath);
  }

  async function copyText(key: string, text: string) {
    try {
      await navigator.clipboard.writeText(text);
      setCopiedKey(key);
      setTimeout(() => setCopiedKey(null), 1600);
    } catch {
      // clipboard permission declined
    }
  }

  return (
    <div className="mt-7 space-y-2.5">
      <form
        onSubmit={handleSubmit}
        className="flex flex-wrap items-center gap-2 rounded-[16px] bg-white p-2 sm:flex-nowrap"
      >
        <div className="flex min-w-0 flex-1 items-center gap-2.5 px-2.5 py-1.5">
          <Link2 className="h-4 w-4 shrink-0 text-[#8e8e93]" />
          <input
            type="text"
            value={value}
            onChange={(e) => setValue(e.target.value)}
            placeholder="Paste GitHub owner/repo, .zip URL, or registry.json"
            aria-label="Community plugin source URL or GitHub repository"
            className="w-full bg-transparent text-[13.5px] text-[#171717] placeholder:text-[#8e8e93] focus:outline-none"
          />
          {value && (
            <button
              type="button"
              onClick={() => {
                setValue("");
                if (hasActiveSource) router.push("/plugins");
              }}
              aria-label="Clear source"
              className="rounded-full p-1 text-[#8e8e93] transition-colors hover:bg-[#f5f5f5] hover:text-[#171717]"
            >
              <X className="h-3.5 w-3.5" />
            </button>
          )}
        </div>

        <div className="flex shrink-0 items-center gap-1.5 px-1">
          {parsed ? (
            <>
              {parsed.kind !== "zip" && (
                <button
                  type="submit"
                  className="apple-press inline-flex h-8 cursor-pointer items-center gap-1.5 rounded-full bg-[#f5f5f5] px-3.5 text-[12px] font-medium text-[#171717]"
                >
                  <span>Preview</span>
                  <ArrowRight className="h-3 w-3" />
                </button>
              )}
              <a
                href={parsed.deepLink}
                className="apple-press inline-flex h-8 items-center gap-1.5 rounded-full bg-[#171717] px-3.5 text-[12px] font-medium text-white"
              >
                <Puzzle className="h-3 w-3" />
                <span>Install in App</span>
              </a>
            </>
          ) : (
            <button
              type="button"
              onClick={() => setShowShareTools((v) => !v)}
              className="apple-press inline-flex h-8 cursor-pointer items-center gap-1.5 rounded-full bg-[#f5f5f5] px-3.5 text-[12px] font-medium text-[#737373] transition-colors hover:text-[#171717]"
            >
              <span>Share link</span>
            </button>
          )}
        </div>
      </form>

      {(showShareTools || parsed?.kind === "repo" || parsed?.kind === "registry") && (
        <div className="flex flex-wrap items-center justify-between gap-2 rounded-[14px] bg-white px-4 py-2.5 text-[12px] text-[#737373]">
          <span className="truncate font-mono-tabular text-[11.5px] text-[#52525b]">
            {parsed?.kind === "repo"
              ? `notchthing://install?repo=${parsed.slug}`
              : parsed?.kind === "registry"
                ? `notchthing://registry/add?url=${parsed.feedUrl}`
                : "notchthing://install?repo=owner/repo"}
          </span>

          <div className="flex shrink-0 items-center gap-1.5">
            {parsed && parsed.kind !== "zip" && (
              <button
                type="button"
                onClick={() =>
                  copyText("web", `https://notchthing.vercel.app${parsed.sharePath}`)
                }
                className="inline-flex cursor-pointer items-center gap-1 rounded-full bg-[#f5f5f5] px-2.5 py-1 text-[11px] font-medium text-[#171717]"
              >
                {copiedKey === "web" ? (
                  <Check className="h-3 w-3 text-[#16a34a]" />
                ) : (
                  <Copy className="h-3 w-3 text-[#737373]" />
                )}
                <span>{copiedKey === "web" ? "Copied URL" : "Copy Web Link"}</span>
              </button>
            )}
            <button
              type="button"
              onClick={() =>
                copyText(
                  "deep",
                  parsed
                    ? parsed.deepLink
                    : "notchthing://install?repo=owner/repo",
                )
              }
              className="inline-flex cursor-pointer items-center gap-1 rounded-full bg-[#f5f5f5] px-2.5 py-1 text-[11px] font-medium text-[#171717]"
            >
              {copiedKey === "deep" ? (
                <Check className="h-3 w-3 text-[#16a34a]" />
              ) : (
                <Copy className="h-3 w-3 text-[#737373]" />
              )}
              <span>{copiedKey === "deep" ? "Copied URI" : "Copy URI"}</span>
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
