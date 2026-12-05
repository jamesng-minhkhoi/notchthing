"use client";

import { useEffect, useRef, type CSSProperties, type KeyboardEvent } from "react";
import Link from "next/link";
import { ArrowRight, Download, ExternalLink, X } from "lucide-react";
import { GITHUB_URL, LATEST_VERSION, SITE_NAME } from "@/lib/constants";
import { pauseSmoothScroll } from "./SmoothScroll";

const menuLinks: ReadonlyArray<{ label: string; href: string }> = [
  { label: "Plugins", href: "/plugins" },
  { label: "Docs", href: "/docs" },
  { label: "Changelog", href: "/changelog" },
  { label: "Privacy", href: "/privacy" },
];

export function MenuMobile({ onClose, closing = false }: { onClose: () => void; closing?: boolean }) {
  const dialogRef = useRef<HTMLElement>(null);

  useEffect(() => {
    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    const resumeScroll = pauseSmoothScroll();
    const focusable = dialogRef.current?.querySelector<HTMLElement>("a, button");
    focusable?.focus();
    return () => {
      document.body.style.overflow = previousOverflow;
      resumeScroll();
    };
  }, []);

  const trapFocus = (event: KeyboardEvent<HTMLElement>) => {
    if (event.key === "Escape") {
      event.preventDefault();
      onClose();
      return;
    }
    if (event.key !== "Tab") return;
    const nodes = dialogRef.current?.querySelectorAll<HTMLElement>("a[href], button:not([disabled])");
    if (!nodes?.length) return;
    const first = nodes[0];
    const last = nodes[nodes.length - 1];
    if (event.shiftKey && document.activeElement === first) {
      event.preventDefault();
      last.focus();
    } else if (!event.shiftKey && document.activeElement === last) {
      event.preventDefault();
      first.focus();
    }
  };

  const closeOnNavigate = () => onClose();

  return (
    <section
      ref={dialogRef}
      role="dialog"
      aria-modal="true"
      aria-label="Main navigation"
      onKeyDown={trapFocus}
      data-closing={closing || undefined}
      data-lenis-prevent
      className="menu-sheet fixed inset-0 z-[100] flex h-[100dvh] flex-col overflow-y-auto bg-[var(--paper)] px-4 pb-8"
    >
      <header className="flex items-center justify-between py-4">
        <span className="text-base font-semibold tracking-[-0.02em]">{SITE_NAME}</span>
        <button type="button" aria-label="Close menu" onClick={onClose} className="inline-flex size-11 items-center justify-center text-[var(--ink)]">
          <X aria-hidden="true" size={18} strokeWidth={1.5} />
        </button>
      </header>
      <nav aria-label="Main" className="mt-6 border-t border-[var(--rule)]">
        {menuLinks.map((item, index) => (
          <Link key={item.href} href={item.href} onClick={closeOnNavigate} style={{ "--i": index } as CSSProperties} className="menu-row flex items-center justify-between border-b border-[var(--rule)] py-4 text-[26px] font-medium tracking-[-0.02em] text-[var(--ink)] no-underline">
            {item.label}<ArrowRight aria-hidden="true" className="text-[var(--muted)]" size={16} strokeWidth={1.5} />
          </Link>
        ))}
        <a href={GITHUB_URL} target="_blank" rel="noopener noreferrer" onClick={closeOnNavigate} style={{ "--i": menuLinks.length } as CSSProperties} className="menu-row flex items-center justify-between border-b border-[var(--rule)] py-4 text-[26px] font-medium tracking-[-0.02em] text-[var(--ink)] no-underline">
          GitHub<ExternalLink aria-hidden="true" className="text-[var(--muted)]" size={16} strokeWidth={1.5} />
        </a>
      </nav>
      <div className="flex-1" />
      <div className="flex flex-col items-stretch gap-3">
        <Link href="/download" onClick={closeOnNavigate} className="inline-flex h-12 items-center justify-center gap-2 rounded-full bg-[var(--pill)] px-[18px] text-sm font-medium text-[var(--paper)] no-underline">
          <Download aria-hidden="true" size={14} />Download for Mac
        </Link>
        <span className="text-center font-mono-tabular text-xs text-[var(--muted)]">v{LATEST_VERSION} · Apple Silicon · macOS 14.2+</span>
      </div>
    </section>
  );
}
