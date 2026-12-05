"use client";

import { useId, useLayoutEffect, useRef, useState, type KeyboardEvent, type ReactNode } from "react";
import { ArrowRight } from "lucide-react";
import { Disclosure } from "./Collapse";

export type IndexPaneItem = {
  id: string;
  label: string;
  content: ReactNode;
  group?: string;
  /** Shown before the label in both the pointer and touch layouts. */
  icon?: ReactNode;
  /** Body-only node for the touch accordion; falls back to `content`. */
  touchContent?: ReactNode;
};

/** Splits items into runs that share a group, keeping order. */
function groupRuns(items: IndexPaneItem[]) {
  const runs: Array<{ group?: string; items: IndexPaneItem[] }> = [];
  for (const item of items) {
    const last = runs[runs.length - 1];
    if (last && last.group === item.group) last.items.push(item);
    else runs.push({ group: item.group, items: [item] });
  }
  return runs;
}

function safeId(value: string) {
  return value.toLowerCase().replace(/[^a-z0-9_-]+/g, "-");
}

export function IndexPane({
  items,
  defaultId,
  title = "Topics",
  paneHeight = 360,
  indexWidth = 220,
  className = "",
}: {
  items: IndexPaneItem[];
  defaultId?: string;
  title?: string;
  paneHeight?: number | string;
  indexWidth?: number;
  className?: string;
}) {
  const baseId = useId();
  const initialId = items.some((item) => item.id === defaultId) ? defaultId : items[0]?.id ?? "";
  // The highlight follows the pointer at once; the pane swaps once the pointer rests 90ms on a row,
  // so a sweep across rows never stacks fading panes. Leaving the list keeps the last row (reach its pane).
  const [hoverId, setHoverId] = useState(initialId ?? "");
  const [previewId, setPreviewId] = useState(initialId ?? "");
  const intent = useRef(0);
  const listRef = useRef<HTMLDivElement>(null);
  const [highlight, setHighlight] = useState<{ top: number; height: number; left: number; width: number } | null>(null);
  const [touchOpenId, setTouchOpenId] = useState(initialId);
  const tabRefs = useRef<Array<HTMLButtonElement | null>>([]);
  const activeId = previewId;
  const show = (id: string, wait = 0) => {
    setHoverId(id);
    window.clearTimeout(intent.current);
    if (wait) intent.current = window.setTimeout(() => setPreviewId(id), wait);
    else setPreviewId(id);
  };

  useLayoutEffect(() => {
    const row = listRef.current?.querySelector<HTMLElement>(`[data-row="${safeId(hoverId)}"]`);
    setHighlight(row ? { top: row.offsetTop, height: row.offsetHeight, left: row.offsetLeft, width: row.offsetWidth } : null);
  }, [hoverId]);
  const activeItem = items.find((item) => item.id === activeId);
  const height = typeof paneHeight === "number" ? `${paneHeight}px` : paneHeight;

  const tabId = (id: string) => `${baseId}-tab-${safeId(id)}`;
  const panelId = `${baseId}-panel`;
  const handleKeyDown = (event: KeyboardEvent<HTMLButtonElement>, index: number) => {
    const direction = event.key === "ArrowDown" ? 1 : event.key === "ArrowUp" ? -1 : 0;
    if (!direction && event.key !== "Home" && event.key !== "End") return;
    event.preventDefault();
    const nextIndex = event.key === "Home"
      ? 0
      : event.key === "End"
        ? items.length - 1
        : (index + direction + items.length) % items.length;
    tabRefs.current[nextIndex]?.focus();
  };

  return (
    <section className={`index-pane ${className}`}>
      <div className="index-pane-pointer grid gap-6" style={{ gridTemplateColumns: `${indexWidth}px minmax(0, 1fr)` }}>
        <div
          role="tablist"
          aria-label={title}
          aria-orientation="vertical"
          ref={listRef}
          onPointerLeave={() => show(previewId)}
          className="relative flex flex-col gap-1"
        >
          {highlight && <span aria-hidden="true" className="index-hl" style={{ transform: `translateY(${highlight.top}px)`, height: highlight.height, left: highlight.left, width: highlight.width }} />}
          {items.map((item, index) => (
            <div key={item.id}>
              {item.group && (index === 0 || items[index - 1]?.group !== item.group) && (
                <h3 id={`index-pane-${safeId(item.group)}`} className={`mb-2 text-[13px] font-normal text-[var(--muted)] ${index === 0 ? "mt-0" : "mt-[22px]"}`}>{item.group}</h3>
              )}
              <button
                ref={(node) => { tabRefs.current[index] = node; }}
                id={tabId(item.id)}
                type="button"
                role="tab"
                aria-controls={panelId}
                aria-selected={activeId === item.id}
                tabIndex={activeId === item.id ? 0 : -1}
                data-row={safeId(item.id)}
                onPointerEnter={() => show(item.id, 90)}
                onFocus={() => show(item.id)}
                onClick={() => show(item.id)}
                onKeyDown={(event) => handleKeyDown(event, index)}
                className={`group relative -mx-3 flex w-full items-center gap-[10px] rounded-[10px] px-3 py-[9px] text-left text-[15.5px] transition-colors duration-150 ${hoverId === item.id || activeId === item.id ? "text-[var(--ink)]" : "text-[var(--dim)]"}`}
              >
                {item.icon && <span aria-hidden="true" className="inline-flex shrink-0">{item.icon}</span>}
                <span className="min-w-0">{item.label}</span>
                <ArrowRight aria-hidden="true" size={14} className="index-go ml-auto shrink-0" />
              </button>
            </div>
          ))}
        </div>
        <div
          id={panelId}
          role="tabpanel"
          aria-labelledby={activeItem ? tabId(activeItem.id) : undefined}
          aria-live="polite"
          className="relative min-w-0 overflow-hidden rounded-2xl bg-[var(--panel)] shadow-[inset_0_0_0_.5px_rgba(236,236,234,.08)]"
          style={{ height }}
        >
          {/* Every pane stays mounted so the outgoing one fades out while the next fades in (board .pn). */}
          {items.map((item) => (
            <div key={item.id} data-active={item.id === activeId} aria-hidden={item.id !== activeId} className="index-pn absolute inset-0 overflow-hidden p-[22px_24px]">
              {item.content}
            </div>
          ))}
        </div>
      </div>

      <div className="index-pane-touch flex-col">
        {groupRuns(items).map((run, runIndex) => (
          <div key={run.group ?? `run-${runIndex}`}>
            {run.group && <h3 className="index-pane-touch-group mt-[18px]! mb-1.5!">{run.group}</h3>}
            <div className="border-b-[.5px] border-[var(--rule)]">
              {run.items.map((item) => (
                <Disclosure
                  key={item.id}
                  open={touchOpenId === item.id}
                  onOpenChange={(isOpen) => setTouchOpenId(isOpen ? item.id : "")}
                  className="border-t-[.5px] border-[var(--rule)]"
                  buttonClassName="py-[14px]"
                  bodyClassName="pb-[18px] text-[var(--body)]"
                  summary={<>
                    {item.icon && <span aria-hidden="true" className="inline-flex shrink-0">{item.icon}</span>}
                    <span className="min-w-0 flex-1 text-[15.5px] text-[var(--ink)]">{item.label}</span>
                  </>}
                >
                  {item.touchContent ?? item.content}
                </Disclosure>
              ))}
            </div>
          </div>
        ))}
      </div>
    </section>
  );
}
