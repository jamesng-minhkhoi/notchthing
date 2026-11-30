"use client";

import { useState } from "react";
import { Check, Copy } from "lucide-react";

export function CodeBlock({
  code,
  filename,
}: {
  code: string;
  filename?: string;
}) {
  const [copied, setCopied] = useState(false);

  const handleCopy = () => {
    void navigator.clipboard.writeText(code);
    setCopied(true);
    setTimeout(() => setCopied(false), 1400);
  };

  return (
    <div className="overflow-hidden rounded-[14px] bg-[#141418] text-[#e4e4e7] shadow-[0_8px_24px_rgba(0,0,0,0.08)] ring-1 ring-black/10">
      <div className="flex items-center justify-between border-b border-white/[0.07] px-4 py-2 text-[11px] text-[#8e8e93]">
        <span className="font-mono-tabular">{filename ?? "code"}</span>
        <button
          type="button"
          onClick={handleCopy}
          className="inline-flex items-center gap-1 rounded-md px-2 py-0.5 text-[11px] text-[#a1a1aa] transition-colors hover:bg-white/10 hover:text-white"
        >
          {copied ? (
            <>
              <Check className="h-3 w-3 text-[#30d158]" />
              <span className="text-[#30d158]">Copied</span>
            </>
          ) : (
            <>
              <Copy className="h-3 w-3" />
              <span>Copy</span>
            </>
          )}
        </button>
      </div>
      <pre className="font-mono-tabular overflow-x-auto p-4 text-[12px] leading-[1.6]">
        <code>{code}</code>
      </pre>
    </div>
  );
}
