import Image from "next/image";
import Link from "next/link";
import { GITHUB_URL, SITE_NAME, STYLES_ON_SALE } from "@/lib/constants";

const footerLinks = [
  { label: "Plugins", href: "/plugins" },
  { label: "Docs", href: "/docs" },
  { label: "Changelog", href: "/changelog" },
  { label: "Privacy", href: "/privacy" },
  ...(STYLES_ON_SALE ? [{ label: "Terms", href: "/terms" }] : []),
];

const focusRing = "no-underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--ink)]";
// Ink at 72% eases to full ink in 150ms, no underline (R8Gaps; matches the header links).
const linkClass = `text-[rgba(236,236,234,.72)] transition-colors duration-150 ease-[cubic-bezier(.22,1,.36,1)] hover:text-[var(--ink)] ${focusRing}`;

// Top padding 28px; the page above supplies ~96px bottom padding for the boards' ~120px gap.
export function Footer() {
  return (
    <footer className="mx-auto box-border flex max-w-[1312px] flex-wrap items-center gap-6 px-[clamp(16px,4vw,64px)] pb-9 pt-7 font-mono-tabular text-xs text-[var(--muted)]">
      <Link href="/" className={`inline-flex items-center gap-2.5 font-sans text-[15px] font-semibold tracking-[-0.02em] text-[var(--ink)] ${focusRing}`}>
        <Image src="/brand-mark.png" alt="" aria-hidden="true" width={24} height={24} />
        {SITE_NAME}
      </Link>
      <span aria-hidden="true" className="site-footer-rule" />
      {footerLinks.map((item) => (
        <Link key={item.href} href={item.href} className={linkClass}>
          {item.label}
        </Link>
      ))}
      <a href={GITHUB_URL} target="_blank" rel="noopener noreferrer" className={linkClass}>
        GitHub
      </a>
      <span>© 2026</span>
    </footer>
  );
}
