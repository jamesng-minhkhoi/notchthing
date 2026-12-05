"use client";

import { useLayoutEffect, useRef, useState, type ReactNode } from "react";
import { AnimatePresence, motion, useReducedMotion } from "motion/react";

const SWAP_EASE: [number, number, number, number] = [0.45, 0, 0.55, 1];
const CONTENT = "inline-flex items-center gap-2 whitespace-nowrap";

/**
 * M1 swap: the outgoing label rises 4px and blurs 2px while the incoming one comes up from
 * 4px below (150ms). The wrapper's real width follows the new label over 300ms, so the
 * surrounding pill resizes instead of snapping. Reduced motion: opacity only, no resize.
 */
export function M1Label({ children, labelKey, className = "" }: { children: ReactNode; labelKey: string; className?: string }) {
  const reduceMotion = useReducedMotion();
  const sizer = useRef<HTMLSpanElement>(null);
  const [width, setWidth] = useState<number>();

  useLayoutEffect(() => {
    const node = sizer.current;
    if (!node) return;
    const read = () => setWidth(Math.ceil(node.getBoundingClientRect().width));
    read();
    const observer = new ResizeObserver(read);
    observer.observe(node);
    return () => observer.disconnect();
  }, [labelKey]);

  const hidden = reduceMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(2px)" };
  return (
    <span
      className={`relative inline-grid items-center align-middle [overflow-x:clip] ${className}`}
      style={{ width, transition: reduceMotion ? "none" : `width 300ms cubic-bezier(${SWAP_EASE.join(",")})` }}
    >
      <span ref={sizer} aria-hidden="true" className={`m1-sizer pointer-events-none invisible absolute left-0 top-0 ${CONTENT}`}>{children}</span>
      <AnimatePresence initial={false}>
        <motion.span
          key={labelKey}
          initial={{ ...hidden, y: reduceMotion ? 0 : 4 }}
          animate={{ opacity: 1, filter: "blur(0px)", y: 0 }}
          exit={{ ...hidden, y: reduceMotion ? 0 : -4 }}
          transition={{ duration: 0.15, ease: SWAP_EASE }}
          className={`col-start-1 row-start-1 ${CONTENT}`}
        >
          {children}
        </motion.span>
      </AnimatePresence>
    </span>
  );
}
