"use client";

import { usePathname } from "next/navigation";
import { Menu } from "lucide-react";
import { useRef, useState } from "react";
import Image from "next/image";
import Link from "next/link";
import { GITHUB_URL, SITE_NAME } from "@/lib/constants";
import { MenuMobile } from "./MenuMobile";

const links: ReadonlyArray<{ label: string; href: string }> = [
  { label: "Plugins", href: "/plugins" },
  { label: "Docs", href: "/docs" },
  { label: "Changelog", href: "/changelog" },
];

function BrandMark() {
  return <Image src="/brand-mark.png" alt="" aria-hidden="true" width={26} height={26} priority />;
}

export function Header() {
  const pathname = usePathname();
  const [menuOpen, setMenuOpen] = useState(false);
  const [menuClosing, setMenuClosing] = useState(false);
  const closeTimer = useRef(0);
  const menuButtonRef = useRef<HTMLButtonElement>(null);

  // Close is 110ms, fade only (M15), then the menu unmounts and focus returns to the button.
  const closeMenu = () => {
    setMenuClosing(true);
    closeTimer.current = window.setTimeout(() => {
      setMenuOpen(false);
      setMenuClosing(false);
      menuButtonRef.current?.focus();
    }, 110);
  };

  return (
    <>
      <header className={`mx-auto flex max-w-[1312px] flex-wrap items-center justify-between gap-6 px-[clamp(16px,4vw,64px)] py-4 sm:py-5 ${pathname === "/" ? "absolute inset-x-0 top-0 z-20" : ""}`}>
        <Link href="/" className="inline-flex items-center gap-2.5 text-[var(--ink)] no-underline">
          <BrandMark />
          <span className="text-base font-semibold tracking-[-0.02em]">{SITE_NAME}</span>
        </Link>

        <nav aria-label="Main" className="hidden flex-wrap items-center gap-7 md:flex">
          {links.map((link) => (
            <Link
              key={link.href}
              href={link.href}
              aria-current={pathname === link.href || (link.href === "/docs" && pathname.startsWith("/docs/")) ? "page" : undefined}
              className={`text-sm no-underline transition-colors hover:text-[var(--ink)] ${pathname === link.href || (link.href === "/docs" && pathname.startsWith("/docs/")) ? "text-[var(--ink)]" : "text-[var(--muted)]"}`}
            >
              {link.label}
            </Link>
          ))}
          <a href={GITHUB_URL} target="_blank" rel="noopener noreferrer" className="text-sm text-[var(--muted)] no-underline transition-colors hover:text-[var(--ink)]">
            GitHub
          </a>
          <Link href="/download" className="inline-flex h-[34px] items-center rounded-full bg-[var(--pill)] px-4 text-[13px] font-medium text-[var(--paper)] no-underline transition-transform duration-150 active:scale-[.97]">
            Download
          </Link>
        </nav>

        <div className="flex items-center gap-1 md:hidden">
          <Link href="/download" className="inline-flex h-[34px] items-center rounded-full bg-[var(--pill)] px-[14px] text-[13px] font-medium text-[var(--paper)] no-underline transition-transform duration-150 active:scale-[.97]">
            Download
          </Link>
          <button
            ref={menuButtonRef}
            type="button"
            aria-label="Open menu"
            aria-expanded={menuOpen}
            onClick={() => { window.clearTimeout(closeTimer.current); setMenuClosing(false); setMenuOpen(true); }}
            className="inline-flex size-11 items-center justify-center rounded-md text-[var(--ink)] transition-transform active:scale-[.97]"
          >
            <Menu aria-hidden="true" size={18} strokeWidth={1.5} />
          </button>
        </div>
      </header>
      {menuOpen && <MenuMobile onClose={closeMenu} closing={menuClosing} />}
    </>
  );
}
