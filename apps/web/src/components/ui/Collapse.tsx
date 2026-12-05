"use client";

import { useId, useState, type ReactNode } from "react";
import { AnimatePresence, motion, useReducedMotion } from "motion/react";
import { ChevronDown } from "lucide-react";

const EASE = [0.22, 1, 0.36, 1] as const;

/** The FAQ accordion (accordion 21 timing): grows 250ms, text rises 4px out of 2px blur, closes in 140ms. */
export function Collapse({ open, children, id, className = "" }: { open: boolean; children: ReactNode; id?: string; className?: string }) {
  const reduce = useReducedMotion();
  return (
    <AnimatePresence initial={false}>
      {open && (
        <motion.div
          key="body"
          id={id}
          initial={reduce ? { opacity: 0 } : { height: 0, opacity: 0 }}
          animate={reduce ? { opacity: 1 } : { height: "auto", opacity: 1 }}
          exit={reduce ? { opacity: 0, transition: { duration: 0.15 } } : { height: 0, opacity: 0, transition: { height: { duration: 0.14, ease: EASE }, opacity: { duration: 0.1 } } }}
          transition={reduce ? { duration: 0.15 } : { height: { duration: 0.25, ease: EASE }, opacity: { duration: 0.15 } }}
          className="overflow-hidden"
        >
          <motion.div initial={reduce ? false : { y: 4, filter: "blur(2px)" }} animate={{ y: 0, filter: "blur(0px)" }} transition={{ duration: 0.2, ease: EASE }} className={className}>
            {children}
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  );
}

/** One chevron that turns 180° (never a swapped glyph). */
export function Chevron({ open, size = 13 }: { open: boolean; size?: number }) {
  return <ChevronDown aria-hidden="true" size={size} strokeWidth={1.5} className={`shrink-0 text-[var(--muted)] transition-transform duration-200 ease-[cubic-bezier(.22,1,.36,1)] motion-reduce:transition-none ${open ? "rotate-180" : ""}`} />;
}

/** A row that opens its body in place. Uncontrolled unless `open` + `onOpenChange` are given. */
export function Disclosure({
  summary,
  children,
  open: controlledOpen,
  onOpenChange,
  icon = "chevron",
  className = "",
  buttonClassName = "",
  bodyClassName = "",
}: {
  summary: ReactNode;
  children: ReactNode;
  open?: boolean;
  onOpenChange?: (open: boolean) => void;
  icon?: "chevron" | "plus";
  className?: string;
  buttonClassName?: string;
  bodyClassName?: string;
}) {
  const [ownOpen, setOwnOpen] = useState(false);
  const open = controlledOpen ?? ownOpen;
  const bodyId = useId();
  const toggle = () => (onOpenChange ? onOpenChange(!open) : setOwnOpen(!open));
  return (
    <div className={className}>
      <button type="button" aria-expanded={open} aria-controls={bodyId} onClick={toggle} className={`flex w-full cursor-pointer items-center gap-3 text-left ${buttonClassName}`}>
        {summary}
        {icon === "plus"
          ? <span aria-hidden="true" className={`inline-block text-lg text-[var(--muted)] transition-transform duration-200 ease-[cubic-bezier(.22,1,.36,1)] motion-reduce:transition-none ${open ? "rotate-45" : ""}`}>+</span>
          : <Chevron open={open} />}
      </button>
      <Collapse open={open} id={bodyId} className={bodyClassName}>{children}</Collapse>
    </div>
  );
}
