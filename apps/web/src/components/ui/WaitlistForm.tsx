"use client";

import { useState, type FormEvent } from "react";
import { M1Label } from "./M1Label";
import { CheckGlyph, Pending } from "./Pending";

type Step = "ready" | "sending" | "done" | "invalid" | "failed";

const MESSAGES: Record<Exclude<Step, "ready" | "sending">, string> = {
  done: "Check your inbox and confirm your email to join the list.",
  invalid: "That doesn’t look like an email address.",
  failed: "Couldn’t add you right now. Please try again later.",
};

/** Windows waitlist: one email field posting to /api/waitlist (Buttondown, double opt-in). */
export function WaitlistForm() {
  const [step, setStep] = useState<Step>("ready");

  const submit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    const data = new FormData(event.currentTarget);
    setStep("sending");
    try {
      const res = await fetch("/api/waitlist", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email: data.get("email"), company: data.get("company") }),
      });
      const json = (await res.json().catch(() => ({}))) as { ok?: boolean; reason?: string };
      setStep(json.ok ? "done" : json.reason === "invalid" ? "invalid" : "failed");
    } catch {
      setStep("failed");
    }
  };

  if (step === "done") {
    return <p role="status" className="m1-swap m-0 flex min-h-10 items-center gap-2 text-[14px] text-[var(--ink)]"><CheckGlyph className="text-[var(--accent)]" />{MESSAGES.done}</p>;
  }

  const message = step === "invalid" || step === "failed" ? MESSAGES[step] : "";
  return (
    <form onSubmit={submit} noValidate className="flex w-full max-w-[460px] flex-col gap-2">
      <div className="flex flex-wrap gap-2">
        <label htmlFor="waitlist-email" className="sr-only">Email address</label>
        <input
          id="waitlist-email"
          name="email"
          type="email"
          required
          autoComplete="email"
          inputMode="email"
          placeholder="you@example.com"
          aria-invalid={step === "invalid" || undefined}
          aria-describedby={message ? "waitlist-message" : undefined}
          onChange={() => step !== "sending" && step !== "ready" && setStep("ready")}
          className="min-h-10 min-w-0 flex-[1_1_220px] rounded-full bg-black px-4 text-[14px] text-[var(--ink)] ring-1 ring-inset ring-white/15 placeholder:text-[var(--muted)] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--ink)] aria-[invalid=true]:ring-[var(--accent)]"
        />
        <input type="text" name="company" tabIndex={-1} autoComplete="off" aria-hidden="true" className="absolute -left-[9999px] h-px w-px opacity-0" />
        <button
          type="submit"
          disabled={step === "sending"}
          className="m1-press inline-flex min-h-10 shrink-0 items-center justify-center whitespace-nowrap rounded-full bg-[var(--pill)] px-[18px] text-sm font-medium text-[var(--paper)] hover:opacity-90 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--ink)] disabled:cursor-progress"
        >
          <M1Label labelKey={step === "sending" ? "sending" : "ready"}>
            {step === "sending" ? <Pending label="Adding…" shimmer /> : "Notify me"}
          </M1Label>
        </button>
      </div>
      <p id="waitlist-message" aria-live="polite" className={`m-0 min-h-[18px] text-[12.5px] ${message ? "text-[var(--accent)]" : "text-[var(--muted)]"}`}>
        {message || "One email when it ships. Unsubscribe anytime."}
      </p>
    </form>
  );
}
