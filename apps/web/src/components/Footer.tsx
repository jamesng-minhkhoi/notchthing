import Link from "next/link";
import { GITHUB_URL, SITE_NAME } from "@/lib/constants";

export function Footer() {
  return (
    <footer className="bg-[#f5f5f5]">
      <div className="mx-auto flex max-w-[820px] flex-col items-center justify-between gap-4 px-6 py-8 text-[12.5px] text-[#a3a3a3] sm:flex-row">
        <div className="flex items-center gap-2">
          <span className="font-medium text-[#171717]">{SITE_NAME}</span>
          <span>·</span>
          <span>macOS 14.2+ Apple Silicon</span>
        </div>

        <nav aria-label="Footer" className="flex items-center gap-5">
          <a
            href={GITHUB_URL}
            target="_blank"
            rel="noopener noreferrer"
            className="transition-colors hover:text-[#171717]"
          >
            GitHub
          </a>
          <Link href="/plugins" className="transition-colors hover:text-[#171717]">
            Plugins
          </Link>
          <Link href="/docs" className="transition-colors hover:text-[#171717]">
            Developers
          </Link>
          <Link href="/changelog" className="transition-colors hover:text-[#171717]">
            Changelog
          </Link>
          <Link href="/privacy" className="transition-colors hover:text-[#171717]">
            Privacy
          </Link>
        </nav>
      </div>
    </footer>
  );
}
