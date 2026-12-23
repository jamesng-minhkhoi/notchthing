"use client";

import { useState } from "react";
import { AnimatePresence, motion, useReducedMotion } from "motion/react";
import { STYLES_ON_SALE } from "@/lib/constants";

const questions = [
  {
    question: "Do I have to know how to code?",
    answer: "Not at all. Install NotchThing and pick from the built-in defaults or one-click community plugins in Settings. No terminal needed.",
  },
  {
    question: "Does it work on Macs without a notch?",
    answer: "Yes. NotchThing switches to a Floating Pill on external monitors or non-notch Macs, and you can pin it left, center, or right in Settings.",
  },
  {
    question: "Is it safe for work Macs and battery life?",
    answer: "NotchThing does not request Screen Recording or System Audio permissions, and disabled plugins use 0% CPU.",
  },
  ...(STYLES_ON_SALE ? [{
    question: "Is it free?",
    answer: "Yes. The app, every plugin and every setting are free. Styles are the one thing you can buy: $9 once, for 3 Macs, with new styles included. Try them all in Settings first.",
  }] : []),
];

export function HomeFaq() {
  const [open, setOpen] = useState(0);
  const reduceMotion = useReducedMotion();

  return (
    <section className="grid gap-10 lg:grid-cols-[.7fr_1.3fr]">
      <h2 className="home-section-title">Questions.<br /><span>Answered plainly.</span></h2>
      <div className="divide-y divide-[var(--rule)] border-y border-[var(--rule)]">
        {questions.map((item, index) => {
          const expanded = open === index;
          return (
            <article key={item.question}>
              <button type="button" aria-expanded={expanded} onClick={() => setOpen(expanded ? -1 : index)} className="flex w-full items-center gap-4 py-5 text-left transition-transform duration-150 ease-[cubic-bezier(.22,1,.36,1)] active:scale-[.99] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--ink)] motion-reduce:transform-none">
                <span className="font-mono-tabular text-xs text-[var(--muted)]">{String(index + 1).padStart(2, "0")}</span>
                <span className="flex-1 text-[16px] font-medium">{item.question}</span>
                <span aria-hidden="true" className={`inline-block text-xl text-[var(--muted)] transition-transform duration-150 ease-[cubic-bezier(.22,1,.36,1)] motion-reduce:transition-none ${expanded ? "rotate-45" : ""}`}>+</span>
              </button>
              <AnimatePresence initial={false}>
                {expanded && <motion.div key="answer" initial={reduceMotion ? { opacity: 0 } : { height: 0, opacity: 0 }} animate={reduceMotion ? { opacity: 1 } : { height: "auto", opacity: 1 }} exit={reduceMotion ? { opacity: 0, transition: { duration: 0.15 } } : { height: 0, opacity: 0, transition: { height: { duration: 0.14 }, opacity: { duration: 0.1 } } }} transition={reduceMotion ? { duration: 0.15 } : { height: { duration: 0.25, ease: [0.22, 1, 0.36, 1] }, opacity: { duration: 0.15 } }} className="overflow-hidden"><motion.p initial={reduceMotion ? false : { y: 4, filter: "blur(2px)" }} animate={{ y: 0, filter: "blur(0px)" }} transition={{ duration: 0.2, ease: [0.22, 1, 0.36, 1] }} className="pb-5 pl-10 pr-8 text-[14px] leading-[1.6] text-[var(--body)]">{item.answer}</motion.p></motion.div>}
              </AnimatePresence>
            </article>
          );
        })}
      </div>
    </section>
  );
}
