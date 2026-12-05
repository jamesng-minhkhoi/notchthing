"use client";

import { AnimatePresence, motion, useReducedMotion } from "motion/react";

export function M1Label({ children, labelKey }: { children: string; labelKey: string }) {
  const reduceMotion = useReducedMotion();
  const ease: [number, number, number, number] = [0.45, 0, 0.55, 1];
  const transition = { duration: 0.15, ease };
  const incoming = reduceMotion
    ? { opacity: 1 }
    : { opacity: 1, y: 0, filter: "blur(0px)" };
  const outgoing = reduceMotion
    ? { opacity: 0 }
    : { opacity: 0, y: -4, filter: "blur(2px)" };

  return (
    <motion.span
      layout="size"
      transition={{ layout: { duration: reduceMotion ? 0 : 0.3, ease } }}
      className="inline-grid align-middle"
    >
      <AnimatePresence initial={false} mode="popLayout">
        <motion.span
          key={labelKey}
          initial={reduceMotion ? { opacity: 0 } : { opacity: 0, y: 4, filter: "blur(2px)" }}
          animate={incoming}
          exit={outgoing}
          transition={transition}
          className="col-start-1 row-start-1 inline-block whitespace-nowrap"
        >
          {children}
        </motion.span>
      </AnimatePresence>
    </motion.span>
  );
}
