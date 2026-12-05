"use client";

import { Fragment, useEffect, useLayoutEffect, useRef, useState, type ReactNode, type KeyboardEvent } from "react";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { Search, ArrowRight } from "lucide-react";
import { SDK_API_ITEMS } from "@/lib/sdk-api";
import { Chevron, Collapse } from "@/components/ui/Collapse";
import { startNavigation } from "@/components/RouteProgress";

const routeGroups = [
  { label: "", routes: [{ title: "Overview", href: "/docs" }, { title: "Quickstart", href: "/docs/quickstart" }] },
  { label: "Build", routes: [{ title: "manifest.json", href: "/docs/manifest" }, { title: "SDK primitives", href: "/docs/sdk" }, { title: "Simulator & testing", href: "/docs/testing" }] },
  { label: "Ship", routes: [{ title: "Sandbox & permissions", href: "/docs/permissions" }, { title: "Local MCP", href: "/docs/mcp" }, { title: "Publish", href: "/docs/publish" }] },
  { label: "Reference", routes: [{ title: "Changelog", href: "/changelog" }] },
];

const subheadings: Record<string, Array<{ title: string; href: string }>> = {
  "/docs": [{ title: "How a plugin works", href: "#how-a-plugin-works" }, { title: "Using an agent?", href: "#using-an-agent" }],
  "/docs/sdk": [{ title: "Layout", href: "#index-pane-layout" }, { title: "Display", href: "#index-pane-display" }, { title: "Interactive", href: "#index-pane-interactive" }, { title: "Data", href: "#index-pane-data" }, { title: "Context", href: "#index-pane-context" }, { title: "Manifest", href: "#index-pane-manifest" }],
  "/docs/quickstart": [{ title: "Create a plugin", href: "#create-a-plugin" }, { title: "TypeScript", href: "#typescript" }],
  "/docs/manifest": [{ title: "Manifest fields", href: "#manifest-fields" }],
  "/docs/testing": [{ title: "Browser simulator", href: "#browser-simulator" }, { title: "Test in CI", href: "#test-in-ci" }],
  "/docs/permissions": [{ title: "Permissions", href: "#permissions" }],
  "/docs/mcp": [{ title: "Connect an agent", href: "#connect-an-agent" }],
  "/docs/publish": [{ title: "Package and publish", href: "#package-and-publish" }],
};

const searchRoutes = routeGroups.flatMap((group) => group.routes).filter((route) => route.href.startsWith("/docs"));

export function DocsShell({ children }: { children: ReactNode }) {
  const pathname = usePathname();
  const title = searchRoutes.find((route) => route.href === pathname)?.title ?? "Docs";
  const wide = pathname === "/docs/sdk";
  const [contentsOpen, setContentsOpen] = useState(false);
  const [searchOpen, setSearchOpen] = useState(false);
  const [searchClosing, setSearchClosing] = useState(false);
  const closeTimer = useRef(0);
  const resultsRef = useRef<HTMLDivElement>(null);
  const [highlight, setHighlight] = useState<{ top: number; height: number } | null>(null);
  const [query, setQuery] = useState("");
  const [activeResult, setActiveResult] = useState(0);
  const triggerRef = useRef<HTMLButtonElement>(null);
  const searchRef = useRef<HTMLInputElement>(null);
  const router = useRouter();
  const matches = [
    ...searchRoutes.filter((item) => item.title.toLowerCase().includes(query.toLowerCase())).map((item) => ({ label: item.title, href: item.href })),
    ...SDK_API_ITEMS.filter((item) => item.signature.toLowerCase().includes(query.toLowerCase())).map((item) => ({ label: item.signature, href: "/docs/sdk" })),
  ].slice(0, 12);

  useEffect(() => {
    if (!searchOpen) return;
    searchRef.current?.focus();
    const onKeyDown = (event: globalThis.KeyboardEvent) => {
      if (event.key === "Escape") closeSearch();
      if (event.key === "ArrowDown") { event.preventDefault(); setActiveResult((value) => (value + 1) % Math.max(matches.length, 1)); }
      if (event.key === "ArrowUp") { event.preventDefault(); setActiveResult((value) => (value - 1 + Math.max(matches.length, 1)) % Math.max(matches.length, 1)); }
      if (event.key === "Enter" && matches[activeResult]) { startNavigation(matches[activeResult].href); router.push(matches[activeResult].href); closeSearch(); }
      if (event.key === "Tab") {
        const controls = document.querySelectorAll<HTMLElement>(".docs-search-dialog input, .docs-search-dialog button");
        const first = controls[0];
        const last = controls[controls.length - 1];
        if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last?.focus(); }
        else if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first?.focus(); }
      }
    };
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  });

  useEffect(() => { setContentsOpen(false); }, [pathname]);

  // One highlight that slides between results (M20) instead of each row lighting up.
  useLayoutEffect(() => {
    const row = resultsRef.current?.querySelectorAll<HTMLElement>("[role=option]")[activeResult];
    setHighlight(row ? { top: row.offsetTop, height: row.offsetHeight } : null);
  }, [activeResult, query, searchOpen]);

  useEffect(() => {
    const onShortcut = (event: globalThis.KeyboardEvent) => {
      if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === "k") {
        event.preventDefault();
        openSearch();
      }
    };
    window.addEventListener("keydown", onShortcut);
    return () => window.removeEventListener("keydown", onShortcut);
  }, []);

  // modal 06 timing from the board: closes in 120ms, then unmounts and returns focus.
  function closeSearch() {
    setSearchClosing(true);
    closeTimer.current = window.setTimeout(() => {
      setSearchOpen(false);
      setSearchClosing(false);
      setQuery("");
      triggerRef.current?.focus();
    }, 120);
  }

  function openSearch() { window.clearTimeout(closeTimer.current); setSearchClosing(false); setSearchOpen(true); setActiveResult(0); }

  function handleSearchKeyDown(event: KeyboardEvent<HTMLInputElement>) {
    if (event.key === "ArrowDown" || event.key === "ArrowUp" || event.key === "Enter") event.preventDefault();
  }

  return (
    <div className="docs-wrap mx-auto max-w-[1312px] px-4 pb-24 pt-8 sm:px-8 lg:px-16 lg:pt-14">
      <button type="button" className="docs-contents-picker" aria-expanded={contentsOpen} onClick={() => setContentsOpen((open) => !open)}>
        <span><span className="text-[var(--muted)]">Docs / </span>{title}</span><Chevron open={contentsOpen} size={15} />
      </button>
      <Collapse open={contentsOpen} className="docs-mobile-routes-wrap"><nav className="docs-mobile-routes" aria-label="Documentation contents">{routeGroups.flatMap((group) => group.routes).map((route) => <Link key={route.href} href={route.href} aria-current={pathname === route.href ? "page" : undefined}>{route.title}</Link>)}</nav></Collapse>
      <div className="docs-layout">
        <aside className="docs-sidebar" aria-label="Documentation navigation">
          <button ref={triggerRef} type="button" className="docs-search-trigger" onClick={openSearch}>
            <Search size={14} aria-hidden="true" /><span>Search</span><kbd>⌘K</kbd>
          </button>
          {routeGroups.map((group) => (
            <div className="docs-nav-group" key={group.label || "overview"}>
              {group.label && <div className="docs-nav-label">{group.label}</div>}
              {group.routes.map((route) => (
                <Fragment key={route.href}>
                  <Link className={pathname === route.href ? "docs-nav-link active" : "docs-nav-link"} href={route.href} aria-current={pathname === route.href ? "page" : undefined}>{route.title}</Link>
                  {subheadings[route.href] && (
                    <Collapse open={pathname === route.href}><div className="docs-subnav">{subheadings[route.href].map((heading) => <a key={heading.href} href={heading.href}>{heading.title}</a>)}</div></Collapse>
                  )}
                </Fragment>
              ))}
            </div>
          ))}
        </aside>
        <div key={pathname} className={wide ? "docs-content docs-content-wide route-fade" : "docs-content route-fade"} id="main-content">{children}</div>
      </div>
      {searchOpen && (
        <div className="docs-search-backdrop" data-closing={searchClosing || undefined} onMouseDown={(event) => { if (event.target === event.currentTarget) closeSearch(); }}>
          <section className="docs-search-dialog" role="dialog" aria-modal="true" aria-label="Search documentation">
            <div className="docs-search-input-wrap"><Search size={16} aria-hidden="true" /><input ref={searchRef} value={query} onChange={(event) => { setQuery(event.target.value); setActiveResult(0); }} onKeyDown={handleSearchKeyDown} placeholder="Search docs and SDK…" aria-label="Search docs and SDK" /><kbd>ESC</kbd></div>
            <div ref={resultsRef} className="docs-search-results" role="listbox" aria-label="Search results" data-lenis-prevent>
              {highlight && matches.length > 0 && <span aria-hidden="true" className="docs-search-hl" style={{ transform: `translateY(${highlight.top}px)`, height: highlight.height }} />}
              {matches.length ? matches.map((result, index) => (
                <button key={`${result.href}-${result.label}`} type="button" role="option" aria-selected={activeResult === index} onMouseEnter={() => setActiveResult(index)} onClick={() => { startNavigation(result.href); router.push(result.href); closeSearch(); }}>
                  <span>{result.label}</span><ArrowRight size={14} aria-hidden="true" />
                </button>
              )) : <p>No matching docs.</p>}
            </div>
          </section>
        </div>
      )}
    </div>
  );
}
