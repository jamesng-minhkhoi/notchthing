import Link from "next/link";
import { GITHUB_URL, SITE_NAME } from "@/lib/constants";

export function Footer() {
  return (
    <footer className="bg-[#fbfbfd]">
      <div className="mx-auto flex max-w-[1040px] flex-col items-center justify-between gap-4 px-6 py-8 text-[13px] text-[#8e8e93] sm:flex-row">
        <div className="flex items-center gap-2.5">
          <span className="font-semibold text-[#111114]">{SITE_NAME}</span>
          <span>·</span>
          <span>macOS 14.2+ Apple Silicon</span>
        </div>

        <nav aria-label="Footer" className="flex items-center gap-6">
          <a
            href={GITHUB_URL}
            target="_blank"
            rel="noopener noreferrer"
            className="transition-colors hover:text-[#111114]"
          >
            GitHub
          </a>
          <Link href="/changelog" className="transition-colors hover:text-[#111114]">
            Changelog
          </Link>
          <Link href="/privacy" className="transition-colors hover:text-[#111114]">
            Privacy
          </Link>
        </nav>
      </div>
    </footer>
  );
}
