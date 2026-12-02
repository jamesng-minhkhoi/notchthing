"use client";

import type { ReactNode } from "react";
import { usePathname } from "next/navigation";
import { motion, useReducedMotion } from "motion/react";

const SILKY_EASE = [0.16, 1, 0.3, 1] as const;

export default function Template({ children }: { children: ReactNode }) {
  const pathname = usePathname();
  const prefersReducedMotion = useReducedMotion();

  return (
    <motion.div
      key={pathname}
      initial={
        prefersReducedMotion
          ? { opacity: 0 }
          : { opacity: 0, y: 10, scale: 0.986, filter: "blur(6px)" }
      }
      animate={{ opacity: 1, y: 0, scale: 1, filter: "blur(0px)" }}
      transition={
        prefersReducedMotion
          ? { duration: 0.14 }
          : { duration: 0.58, ease: SILKY_EASE }
      }
    >
      {children}
    </motion.div>
  );
}
